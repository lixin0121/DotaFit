// MacGameNoNotch: one global switch that forces a notched MacBook screen into a
// 16:10 (or any chosen) mode so games are not covered by the camera housing.
// While on, any change back (by a game, Wine, System Settings) is undone.
//
//   Toggle: menu bar icon, ⌃⌥⌘G, or `MacGameNoNotch toggle|on|off` from a shell.
#import <Cocoa/Cocoa.h>
#import <Carbon/Carbon.h>
#import <CoreGraphics/CoreGraphics.h>
#include <sys/file.h>

static NSString *const kAppName = @"MacGameNoNotch";
static NSString *const kAgentLabel = @"local.xin.macgamenonotch";
static NSString *const kCommandNote = @"local.xin.macgamenonotch.command";
static const double kReapplyDelay = 1.0;   // seconds between re-switch attempts
// Fighting another program over the mode can hang WindowServer, so give up
// (turn off) if the mode is changed back this many times within the window.
enum { kFightLimit = 3 };
static const double kFightWindow = 20.0;

#pragma mark - Display helpers

static NSString *modeKey(CGDisplayModeRef m) {
    return [NSString stringWithFormat:@"%zux%zu@%zux%zu",
            CGDisplayModeGetWidth(m), CGDisplayModeGetHeight(m),
            CGDisplayModeGetPixelWidth(m), CGDisplayModeGetPixelHeight(m)];
}

static NSString *modeLabel(CGDisplayModeRef m) {
    return [NSString stringWithFormat:@"%zu × %zu", CGDisplayModeGetWidth(m), CGDisplayModeGetHeight(m)];
}

static BOOL sameSize(CGDisplayModeRef a, CGDisplayModeRef b) {
    return a && b && [modeKey(a) isEqualToString:modeKey(b)];
}

// Built-in screen if present, otherwise the main display.
static CGDirectDisplayID targetDisplay(void) {
    CGDirectDisplayID ids[16]; uint32_t n = 0;
    CGGetActiveDisplayList(16, ids, &n);
    for (uint32_t i = 0; i < n; i++)
        if (CGDisplayIsBuiltin(ids[i]) && !CGDisplayIsInMirrorSet(ids[i])) return ids[i];
    return CGMainDisplayID();
}

static NSArray *displayModes(CGDirectDisplayID d) {
    NSDictionary *opts = @{(__bridge NSString *)kCGDisplayShowDuplicateLowResolutionModes: @YES};
    NSArray *all = CFBridgingRelease(CGDisplayCopyAllDisplayModes(d, (__bridge CFDictionaryRef)opts));
    NSMutableArray *usable = [NSMutableArray array];
    for (id o in all)
        if (CGDisplayModeIsUsableForDesktopGUI((__bridge CGDisplayModeRef)o)) [usable addObject:o];
    return usable;
}

// Returns a retained mode, or NULL with a reason.
// Physical panel width in pixels (e.g. 3024 on a 14-inch MacBook Pro).
static size_t nativePixelWidth(CGDirectDisplayID d) {
    size_t best = 0, widest1x = 0;
    for (id o in displayModes(d)) {
        CGDisplayModeRef m = (__bridge CGDisplayModeRef)o;
        size_t pw = CGDisplayModeGetPixelWidth(m);
        if (CGDisplayModeGetIOFlags(m) & kDisplayModeNativeFlag) best = MAX(best, pw);
        if (pw == CGDisplayModeGetWidth(m)) widest1x = MAX(widest1x, pw);
    }
    return best ?: widest1x;
}

static BOOL is1610(CGDisplayModeRef m) {
    // Fractional scaled heights can round by one logical point.
    size_t w = CGDisplayModeGetWidth(m), pw = CGDisplayModeGetPixelWidth(m);
    return fabs(CGDisplayModeGetHeight(m) - w * 0.625) <= 1.0 &&
           fabs(CGDisplayModeGetPixelHeight(m) - pw * 0.625) <= 2.0;
}

// key "" = automatic: the point-to-point 16:10 mode (pixel width = panel width,
// Retina 2x), else 16:10 at the desktop's width. Prefers the current refresh rate.
static CGDisplayModeRef findTarget(CGDirectDisplayID d, CGDisplayModeRef cur, NSString *key, NSString **why) {
    BOOL automatic = key.length == 0;
    size_t native = nativePixelWidth(d);
    size_t width = CGDisplayModeGetWidth(cur), pixels = CGDisplayModeGetPixelWidth(cur);
    for (int pass = automatic ? 0 : 2; pass < 3; pass++) {
        CGDisplayModeRef best = NULL;
        for (id o in displayModes(d)) {
            CGDisplayModeRef m = (__bridge CGDisplayModeRef)o;
            size_t w = CGDisplayModeGetWidth(m), pw = CGDisplayModeGetPixelWidth(m);
            BOOL match = pass == 0 ? (is1610(m) && pw == native && pw == 2 * w)
                       : pass == 1 ? (is1610(m) && w == width && pw == pixels)
                       : [modeKey(m) isEqualToString:key];
            if (!match) continue;
            if (fabs(CGDisplayModeGetRefreshRate(m) - CGDisplayModeGetRefreshRate(cur)) < 0.01) { best = m; break; }
            if (!best) best = m;
        }
        if (best) return CGDisplayModeRetain(best);
        if (pass == 1) break;
    }
    *why = automatic ? @"没有可用的 16:10 模式" : @"所选分辨率不可用";
    return NULL;
}

#pragma mark - App

@interface Fit : NSObject <NSMenuDelegate>
- (void)setOn:(BOOL)on;
@property (readonly) BOOL on;
@end

@implementation Fit {
    NSStatusItem *_item;
    NSString *_dir, *_status;
    CGDirectDisplayID _display;
    CGDisplayModeRef _orig, _target;
    int _reapplies;
    CFAbsoluteTime _lastApply, _fights[kFightLimit];
    EventHotKeyRef _hotKey;
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    _dir = [NSHomeDirectory() stringByAppendingString:@"/Library/Application Support/MacGameNoNotch"];
    [NSFileManager.defaultManager createDirectoryAtPath:_dir withIntermediateDirectories:YES attributes:nil error:nil];
    [NSUserDefaults.standardUserDefaults registerDefaults:@{@"mode": @""}];

    _item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    NSMenu *menu = [NSMenu new];
    menu.delegate = self;
    _item.menu = menu;
    [self setStatus:@"关闭"];
    [self registerHotKey];
    [NSDistributedNotificationCenter.defaultCenter addObserver:self selector:@selector(command:)
                                                          name:kCommandNote object:nil];
    [NSTimer scheduledTimerWithTimeInterval:0.5 target:self selector:@selector(enforce) userInfo:nil repeats:YES];
    return self;
}

- (BOOL)on { return _target != NULL; }
- (NSString *)modeSetting { return [NSUserDefaults.standardUserDefaults stringForKey:@"mode"] ?: @""; }

- (void)setStatus:(NSString *)s {
    _status = s;
    [s writeToFile:[_dir stringByAppendingPathComponent:@"status.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    NSImage *img = [NSImage imageWithSystemSymbolName:self.on ? @"lock.display" : @"display"
                             accessibilityDescription:kAppName];
    img.template = YES;
    _item.button.image = img;
    _item.button.appearsDisabled = !self.on;
    _item.button.toolTip = [NSString stringWithFormat:@"%@：%@", kAppName, s];
}

static OSStatus hotKeyPressed(EventHandlerCallRef call, EventRef event, void *fit) {
    Fit *f = (__bridge Fit *)fit;
    [f setOn:!f.on];
    return noErr;
}

// Global shortcut ⌃⌥⌘G; Carbon hot keys need no Accessibility permission.
- (void)registerHotKey {
    EventTypeSpec spec = {kEventClassKeyboard, kEventHotKeyPressed};
    InstallApplicationEventHandler(&hotKeyPressed, 1, &spec, (__bridge void *)self, NULL);
    EventHotKeyID hid = {'MGNN', 1};
    if (RegisterEventHotKey(kVK_ANSI_G, controlKey | optionKey | cmdKey, hid, GetApplicationEventTarget(), 0, &_hotKey) != noErr)
        [self setStatus:@"快捷键 ⌃⌥⌘G 被占用，请用菜单切换"];
}

- (void)command:(NSNotification *)n {
    NSString *c = n.userInfo[@"command"];
    if ([c isEqualToString:@"on"]) [self setOn:YES];
    else if ([c isEqualToString:@"off"]) [self setOn:NO];
    else if ([c isEqualToString:@"toggle"]) [self setOn:!self.on];
    else if ([c isEqualToString:@"menu"]) [_item.button performClick:nil];   // opened again from Finder
}

#pragma mark Switching

- (void)setOn:(BOOL)on {
    if (on == self.on) return;
    if (!on) { [self restore]; return; }

    _display = targetDisplay();
    CGDisplayModeRef cur = CGDisplayCopyDisplayMode(_display);
    if (!cur) { [self setStatus:@"读取当前分辨率失败"]; return; }
    NSString *why = nil;
    CGDisplayModeRef t = findTarget(_display, cur, self.modeSetting, &why);
    if (!t) { CGDisplayModeRelease(cur); [self setStatus:why]; return; }
    if (!sameSize(cur, t) && CGDisplaySetDisplayMode(_display, t, NULL) != kCGErrorSuccess) {
        CGDisplayModeRelease(cur); CGDisplayModeRelease(t);
        [self setStatus:@"切换分辨率失败"];
        return;
    }
    _orig = cur; _target = t;
    _reapplies = 0;
    _lastApply = CFAbsoluteTimeGetCurrent();
    [self setStatus:[NSString stringWithFormat:@"开启：%@（关闭后恢复 %@）", modeLabel(t), modeLabel(cur)]];
}

// Undo any change back while the switch is on.
- (void)enforce {
    if (!self.on) return;
    CGDisplayModeRef cur = CGDisplayCopyDisplayMode(_display);
    BOOL ok = sameSize(cur, _target);
    NSString *was = cur ? modeLabel(cur) : @"?";
    if (cur) CGDisplayModeRelease(cur);
    if (ok || CFAbsoluteTimeGetCurrent() - _lastApply < kReapplyDelay) return;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    NSString *front = NSWorkspace.sharedWorkspace.frontmostApplication.localizedName ?: @"?";
    NSString *line;
    if (_reapplies >= kFightLimit - 1 && now - _fights[_reapplies % kFightLimit] < kFightWindow) {
        line = [NSString stringWithFormat:@"%@ 被改成 %@（前台：%@），%d 秒内被改回 %d 次，已自动关闭以免卡死",
                [NSDate.date descriptionWithLocale:nil], was, front, (int)kFightWindow, kFightLimit];
        CGDisplayModeRelease(_orig); _orig = NULL;      // leave the mode the other program chose
        CGDisplayModeRelease(_target); _target = NULL;
        [self setStatus:@"检测到别的程序在改分辨率，已自动关闭（见 log.txt）"];
    } else {
        _fights[_reapplies % kFightLimit] = now;
        _reapplies++;
        _lastApply = now;
        CGError e = CGDisplaySetDisplayMode(_display, _target, NULL);
        line = [NSString stringWithFormat:@"%@ 被改成 %@（前台：%@），%@切回（第 %d 次）",
                [NSDate.date descriptionWithLocale:nil], was, front, e ? @"暂时无法" : @"已", _reapplies];
        [self setStatus:[NSString stringWithFormat:@"开启：%@ · %@", modeLabel(_target), line]];
    }
    NSFileHandle *log = [NSFileHandle fileHandleForWritingAtPath:[_dir stringByAppendingPathComponent:@"log.txt"]];
    if (!log) {
        [NSFileManager.defaultManager createFileAtPath:[_dir stringByAppendingPathComponent:@"log.txt"] contents:nil attributes:nil];
        log = [NSFileHandle fileHandleForWritingAtPath:[_dir stringByAppendingPathComponent:@"log.txt"]];
    }
    [log seekToEndOfFile];
    [log writeData:[[line stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding]];
    [log closeFile];
}

- (void)restore {
    if (!_orig) return;
    CGDisplaySetDisplayMode(_display, _orig, NULL);
    NSString *text = modeLabel(_orig);
    CGDisplayModeRelease(_orig); _orig = NULL;
    CGDisplayModeRelease(_target); _target = NULL;
    [self setStatus:[NSString stringWithFormat:@"关闭：已恢复 %@", text]];
}

#pragma mark Menu

- (NSMenuItem *)add:(NSMenu *)m title:(NSString *)t action:(SEL)a {
    NSMenuItem *i = [m addItemWithTitle:t action:a keyEquivalent:@""];
    i.target = self;
    return i;
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
    [menu removeAllItems];
    NSMenuItem *sw = [self add:menu title:@"强制 16:10（避开刘海）" action:@selector(toggle)];
    sw.state = self.on;
    sw.keyEquivalent = @"g";
    sw.keyEquivalentModifierMask = NSEventModifierFlagControl | NSEventModifierFlagOption | NSEventModifierFlagCommand;
    [menu addItemWithTitle:_status action:nil keyEquivalent:@""].enabled = NO;
    [menu addItem:NSMenuItem.separatorItem];

    NSMenu *modeMenu = [NSMenu new];
    NSString *setting = self.modeSetting;
    NSMenuItem *autoItem = [self add:modeMenu title:@"自动：点对点 16:10" action:@selector(chooseMode:)];
    autoItem.representedObject = @"";
    autoItem.state = setting.length == 0;
    [modeMenu addItem:NSMenuItem.separatorItem];
    CGDirectDisplayID d = targetDisplay();
    CGDisplayModeRef desk = _orig ? CGDisplayModeRetain(_orig) : CGDisplayCopyDisplayMode(d);
    NSString *deskKey = desk ? modeKey(desk) : @"";
    if (desk) CGDisplayModeRelease(desk);
    size_t native = nativePixelWidth(d);
    NSMutableDictionary<NSString *, id> *unique = [NSMutableDictionary dictionary];
    for (id o in displayModes(d)) {
        NSString *k = modeKey((__bridge CGDisplayModeRef)o);
        if (!unique[k]) unique[k] = o;
    }
    NSArray *sorted = [unique.allValues sortedArrayUsingComparator:^NSComparisonResult(id x, id y) {
        CGDisplayModeRef a = (__bridge CGDisplayModeRef)x, b = (__bridge CGDisplayModeRef)y;
        size_t aw = CGDisplayModeGetWidth(a), bw = CGDisplayModeGetWidth(b);
        size_t ah = CGDisplayModeGetHeight(a), bh = CGDisplayModeGetHeight(b);
        if (aw != bw) return aw > bw ? NSOrderedAscending : NSOrderedDescending;
        if (ah != bh) return ah > bh ? NSOrderedAscending : NSOrderedDescending;
        return CGDisplayModeGetPixelWidth(a) > CGDisplayModeGetPixelWidth(b) ? NSOrderedAscending : NSOrderedDescending;
    }];
    for (id o in sorted) {
        CGDisplayModeRef m = (__bridge CGDisplayModeRef)o;
        NSString *key = modeKey(m);
        double ratio = (double)CGDisplayModeGetWidth(m) / CGDisplayModeGetHeight(m);
        NSString *tag = fabs(ratio - 1.6) < 0.01 ? @"  16:10" : (fabs(ratio - 16.0 / 9) < 0.01 ? @"  16:9" : @"");
        BOOL oneToOne = CGDisplayModeGetPixelWidth(m) == native;
        NSString *title = [NSString stringWithFormat:@"%@%@  ·  %zu×%zu 像素%@%@", modeLabel(m), tag,
                           CGDisplayModeGetPixelWidth(m), CGDisplayModeGetPixelHeight(m),
                           oneToOne ? @"  点对点" : @"",
                           [key isEqualToString:deskKey] ? @"  （桌面）" : @""];
        NSMenuItem *i = [self add:modeMenu title:title action:@selector(chooseMode:)];
        i.representedObject = key;
        i.state = [key isEqualToString:setting];
    }
    [menu addItemWithTitle:@"目标分辨率" action:nil keyEquivalent:@""].submenu = modeMenu;
    [self add:menu title:@"登录时启动" action:@selector(toggleLogin)].state = self.loginEnabled;
    [menu addItem:NSMenuItem.separatorItem];
    [self add:menu title:@"退出 MacGameNoNotch" action:@selector(quit)];
}

#pragma mark Actions

- (void)toggle { [self setOn:!self.on]; }

- (void)chooseMode:(NSMenuItem *)i {
    [NSUserDefaults.standardUserDefaults setObject:i.representedObject forKey:@"mode"];
    if (self.on) { [self setOn:NO]; [self setOn:YES]; }
}

- (NSString *)agentPath {
    return [NSHomeDirectory() stringByAppendingFormat:@"/Library/LaunchAgents/%@.plist", kAgentLabel];
}

- (BOOL)loginEnabled { return [NSFileManager.defaultManager fileExistsAtPath:self.agentPath]; }

- (void)toggleLogin {
    if (self.loginEnabled) {
        [NSFileManager.defaultManager removeItemAtPath:self.agentPath error:nil];
        return;
    }
    NSDictionary *plist = @{
        @"Label": kAgentLabel,
        @"ProgramArguments": @[NSBundle.mainBundle.executablePath],
        @"RunAtLoad": @YES,
        @"KeepAlive": @{@"SuccessfulExit": @NO},
        @"LimitLoadToSessionType": @"Aqua",
        @"ThrottleInterval": @30};
    [NSFileManager.defaultManager createDirectoryAtPath:self.agentPath.stringByDeletingLastPathComponent
                            withIntermediateDirectories:YES attributes:nil error:nil];
    [plist writeToURL:[NSURL fileURLWithPath:self.agentPath] error:nil];
}

- (void)quit {
    [self restore];
    exit(0);   // clean exit: launchd's KeepAlive will not relaunch
}

@end

int main(int argc, char **argv) {
    @autoreleasepool {
        // `MacGameNoNotch toggle|on|off` controls the running instance.
        // (Finder/Xcode may pass flags such as -psn_… or -NSDocument…; ignore those.)
        if (argc > 1 && argv[1][0] != '-') {
            NSString *c = @(argv[1]);
            if (![@[@"toggle", @"on", @"off"] containsObject:c]) {
                fprintf(stderr, "Usage: MacGameNoNotch [toggle|on|off]\n");
                return 2;
            }
            [NSDistributedNotificationCenter.defaultCenter postNotificationName:kCommandNote object:nil
                                                                       userInfo:@{@"command": c}
                                                             deliverImmediately:YES];
            return 0;
        }
        NSString *dir = [NSHomeDirectory() stringByAppendingString:@"/Library/Application Support/MacGameNoNotch"];
        [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        int fd = open([[dir stringByAppendingString:@"/lock"] fileSystemRepresentation], O_CREAT | O_RDWR, 0600);
        if (fd < 0 || flock(fd, LOCK_EX | LOCK_NB)) {
            // Double-clicked in /Applications while running: show its menu.
            [NSDistributedNotificationCenter.defaultCenter postNotificationName:kCommandNote object:nil
                                                                       userInfo:@{@"command": @"menu"}
                                                             deliverImmediately:YES];
            fprintf(stderr, "MacGameNoNotch is already running (its menu is in the menu bar).\n");
            return 0;
        }
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
        static Fit *fit;
        fit = [Fit new];

        // Restore the desktop on logout / launchctl bootout.
        signal(SIGTERM, SIG_IGN);
        static dispatch_source_t term;
        term = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, SIGTERM, 0, dispatch_get_main_queue());
        dispatch_source_set_event_handler(term, ^{ [fit quit]; });
        dispatch_resume(term);
        [NSApp run];
    }
    return 0;
}

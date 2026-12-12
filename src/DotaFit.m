#import <Cocoa/Cocoa.h>
#import <CoreGraphics/CoreGraphics.h>
#include <sys/file.h>
static CGDirectDisplayID d;
static CGDisplayModeRef orig;
static int32_t selectedMode;
// Require a camera cutout and a desktop taller than 16:10.
static BOOL hasCameraInset(CGDirectDisplayID display) {
    if (@available(macOS 12.0, *)) {
        for (NSScreen *screen in NSScreen.screens) {
            if ([screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue] == display)
                return screen.safeAreaInsets.top > 0;
        }
    }
    return NO;
}
static NSString *dir;
static void note(NSString *s){
 [s writeToFile:[dir stringByAppendingPathComponent:@"status.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
}
static void restore(void){
 if(!orig)return;
 CGDisplayModeRef now=CGDisplayCopyDisplayMode(d);
 if(!now)return;
 if(CGDisplayModeGetIODisplayModeID(now)==selectedMode&&CGDisplaySetDisplayMode(d,orig,NULL)){CGDisplayModeRelease(now);note(@"restore retry");return;}
 CGDisplayModeRelease(now);CGDisplayModeRelease(orig);orig=NULL;
 now=CGDisplayCopyDisplayMode(d);
 if(now){note([NSString stringWithFormat:@"restored %zu x %zu",CGDisplayModeGetWidth(now),CGDisplayModeGetHeight(now)]);CGDisplayModeRelease(now);}
}
static void start(void){
 CGDirectDisplayID ids[16];uint32_t n=0;d=0;
 CGGetActiveDisplayList(16,ids,&n);
 for(int i=0;i<n;i++)if(CGDisplayIsBuiltin(ids[i])&&!CGDisplayIsInMirrorSet(ids[i]))d=ids[i];
 if(!d){note(@"no internal screen");return;}
 CGDisplayModeRef cur=CGDisplayCopyDisplayMode(d);if(!cur)return;
 size_t width=CGDisplayModeGetWidth(cur), pixels=CGDisplayModeGetPixelWidth(cur);
 if(!hasCameraInset(d) || CGDisplayModeGetHeight(cur)<=width*5/8+1){
     CGDisplayModeRelease(cur);note(@"no extra camera area, skipped");return;
 }
 CFArrayRef a=CGDisplayCopyAllDisplayModes(d,(__bridge CFDictionaryRef)@{(__bridge NSString*)kCGDisplayShowDuplicateLowResolutionModes:@YES});
 if(!a){CGDisplayModeRelease(cur);return;}
 for(int i=0;i<CFArrayGetCount(a);i++){
 CGDisplayModeRef m=(CGDisplayModeRef)CFArrayGetValueAtIndex(a,i);
 // Fractional scaled heights can round by one logical point.
 if (CGDisplayModeGetWidth(m) != width || CGDisplayModeGetPixelWidth(m) != pixels ||
     fabs(CGDisplayModeGetHeight(m) - width * 0.625) > 1.0 ||
     fabs(CGDisplayModeGetPixelHeight(m) - pixels * 0.625) > 2.0 ||
     fabs(CGDisplayModeGetRefreshRate(m) - CGDisplayModeGetRefreshRate(cur)) >= 0.01)
     continue;
 if (CGDisplaySetDisplayMode(d,m,NULL) == kCGErrorSuccess) {
     selectedMode=CGDisplayModeGetIODisplayModeID(m);
     orig=cur;
     break;
 }
 }
 CFRelease(a);if(!orig){CGDisplayModeRelease(cur);note(@"no matching mode");return;}
 CGDisplayModeRef z=CGDisplayCopyDisplayMode(d);if(z){note([NSString stringWithFormat:@"game %zu x %zu pixels %zu x %zu",CGDisplayModeGetWidth(z),CGDisplayModeGetHeight(z),CGDisplayModeGetPixelWidth(z),CGDisplayModeGetPixelHeight(z)]);CGDisplayModeRelease(z);}
}
int main(){@autoreleasepool{
 dir=[NSHomeDirectory() stringByAppendingString:@"/Library/Application Support/DotaFit"];
 int fd=open([[dir stringByAppendingString:@"/lock"] fileSystemRepresentation],O_CREAT|O_RDWR,0600);if(fd<0||flock(fd,LOCK_EX|LOCK_NB))return 0;
 [NSApplication sharedApplication];[NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
 note(@"ready");
 __block BOOL last=NO;
 [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *timer){
 BOOL active=[NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.tencent.yybmac.app.com.tencent.macexe.com.steampowered.steam.570"].count>0;
 if(active&&!last&&!orig)start();
 if(!active&&orig)restore();
 last=active;
 }];
 [[NSNotificationCenter defaultCenter] addObserverForName:NSApplicationWillTerminateNotification object:nil queue:nil usingBlock:^(NSNotification *n){restore();}];
 [NSApp run];}return 0;}

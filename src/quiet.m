#import "quiet.h"
static NSString *state;
static BOOL prev;
static NSMutableDictionary *pending;
static void save(void){[pending writeToFile:state atomically:YES];}
static void update(BOOL game){
 NSError *e=nil;
 if(game){
 if(!prev){
 setup();
 if(uc&&[uc enabled])pending[@"uc"]=@YES;
 if(br&&[br isAutobrightnessEnabledWithError:&e]&&!e)pending[@"ab"]=@YES;
 save();
 if(pending[@"uc"])[uc setEnabled:NO];
 if(pending[@"ab"])[br setAutoBrightnessEnabled:NO error:&e];
 }
 }else{
 if(pending.count){
 setup();
 if(pending[@"uc"]&&uc){[uc setEnabled:YES];if([uc enabled])[pending removeObjectForKey:@"uc"];}
 if(pending[@"ab"]&&br&&[br setAutoBrightnessEnabled:YES error:&e]&&!e)[pending removeObjectForKey:@"ab"];
 save();
 }
 }
 if(prev!=game||pending.count)report(game?@"playing":pending.count?@"restore pending":@"restored");
 prev=game;
}
int main(){@autoreleasepool{
 [NSApplication sharedApplication];[NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
 setup();
 int fd=open([[dir stringByAppendingString:@"/quiet.lock"] fileSystemRepresentation],O_CREAT|O_RDWR,0600);if(fd<0||flock(fd,LOCK_EX|LOCK_NB))return 0;
 state=[dir stringByAppendingString:@"/restore.plist"];
 pending=[NSMutableDictionary dictionaryWithContentsOfFile:state]?:[NSMutableDictionary dictionary];
 report(@"ready");
 [NSTimer scheduledTimerWithTimeInterval:2 repeats:YES block:^(NSTimer*t){
 BOOL game=[NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.tencent.yybmac.app.com.tencent.macexe.com.steampowered.steam.570"].count>0;
 if(game||prev||pending.count)update(game);
 }];
 [[NSNotificationCenter defaultCenter]addObserverForName:NSApplicationWillTerminateNotification object:nil queue:nil usingBlock:^(NSNotification*n){update(NO);}];
 [NSApp run];}return 0;}

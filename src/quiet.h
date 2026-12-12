#import <Cocoa/Cocoa.h>
#import <CoreGraphics/CoreGraphics.h>
#import <dlfcn.h>
#import <sys/file.h>
@interface NSObject (Helpers)
+(id)sharedPreferences;
-(BOOL)enabled;
-(void)setEnabled:(BOOL)b;
-(BOOL)activateWithError:(NSError**)e;
-(id)newDisplayClientForID:(NSUInteger)i withError:(NSError**)e;
-(id)brightnessClient;
-(BOOL)isAutobrightnessEnabledWithError:(NSError**)e;
-(BOOL)setAutoBrightnessEnabled:(BOOL)b error:(NSError**)e;
@end
static id cb,display,br,uc;
static NSString *dir;
static void setup(void){
dir=[NSHomeDirectory() stringByAppendingString:@"/Library/Application Support/MacGameNoNotch"];
dlopen("/System/Library/PrivateFrameworks/UniversalControl.framework/UniversalControl",RTLD_LAZY);
uc=[NSClassFromString(@"UVCPreferences") sharedPreferences];
dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness",RTLD_LAZY);
cb=[NSClassFromString(@"CBClient") new];
NSError *e=nil;
[cb activateWithError:&e];
CGDirectDisplayID ids[16];uint32_t n=0;
CGGetActiveDisplayList(16,ids,&n);
for(int i=0;i<n;i++)if(CGDisplayIsBuiltin(ids[i]))display=[cb newDisplayClientForID:ids[i] withError:&e];
br=[display brightnessClient];
}
static void report(NSString*s){
NSError *e=nil;BOOL b=[br isAutobrightnessEnabledWithError:&e];
[[NSString stringWithFormat:@"%@ UC=%d AB=%d %@\n",s,uc?(int)[uc enabled]:-1,br&&!e?(int)b:-1,e?e.domain:@""] writeToFile:[dir stringByAppendingString:@"/quiet-status"] atomically:YES encoding:4 error:nil];
}

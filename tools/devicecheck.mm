// Verification after boot. No provider is linked or registered by this executable.
// Only the normal Metal device and the system's VideoToolbox client APIs are used.
#include "Conference.h"
#include <Metal/Metal.h>
#include <VideoToolbox/VTVideoEncoderList.h>
#include <CoreFoundation/CoreFoundation.h>
#include <cstdio>
#include <dlfcn.h>
#include <cstdlib>
#include <cstring>
#include <unistd.h>
extern "C" int clientMain(int, char **);
static int countProviders() {
    auto key=static_cast<CFStringRef const *>(dlsym(RTLD_DEFAULT,"kVTVideoEncoderList_EncoderID"));
    if(!key||!*key)return -1;
    CFArrayRef list=nullptr;
    if(VTCopyVideoEncoderList(nullptr,&list)||!list)return -1;
    int matches=0;
    for (CFIndex i=0; i<CFArrayGetCount(list);++i){
        auto d=static_cast<CFDictionaryRef>(CFArrayGetValueAtIndex(list,i));
        auto name=CFDictionaryGetValue(d,*key);
        if(name&&CFEqual(name,REIMS_CONFERENCE_ID))++matches;
    }
    CFRelease(list);return matches;
}
extern "C" OSStatus verifyProviderAvailable(void){
    return countProviders()==1?0:-12908;
}
int main(int argc,char **argv){
    @autoreleasepool {
        alarm(40);
        setbuf(stdout,nullptr);
        if(argc!=4)return 60;
        const char *flag=std::getenv("RGFX_CONFERENCE_TRIAL");
        const bool enabled=!flag||std::strcmp(flag,"0")!=0;
        if(!MTLCreateSystemDefaultDevice())return 61;
        CFAbsoluteTime start=CFAbsoluteTimeGetCurrent();
        int count=0;
        for(int i=0;i<(enabled?450:30);i++){
            usleep(10000);count=countProviders();if(count!=0)break;
        }
        std::printf("observed available=%d registered=%d time_ms=%.2f\n",enabled,count,(CFAbsoluteTimeGetCurrent()-start)*1000);
        if(count!=(enabled?1:0))return 62;
        return clientMain(argc,argv);
    }
}

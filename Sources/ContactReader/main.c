#include <CoreFoundation/CoreFoundation.h>
#include <CoreGraphics/CoreGraphics.h>
#include <dlfcn.h>
#include <signal.h>
#include <stdatomic.h>
#include <stdio.h>
#include <math.h>
#include <unistd.h>
#include <fcntl.h>
#include <time.h>
#include <sys/sysctl.h>
#include <sys/stat.h>

// Experimental private ABI. Read only the first contact prefix, never stride an
// undocumented array. Any additional contacts veto the entire interaction.
typedef struct {
    int32_t frame;
    double time;
    int32_t path, phase, finger, hand;
    float x, y;
} Prefix;
_Static_assert(offsetof(Prefix,x)==32,"Unexpected layout");
typedef const void *Device;
typedef int (*Callback)(Device,const Prefix*,int,double,int);
static atomic_int frames, valid, multi, invalid, phases, right, released;
static volatile sig_atomic_t done;
static bool probe;
static int stream;
static void finish(int sig) { done=1; }
static unsigned modifiers(void) {
    const unsigned bits[]={16,8,2,4,32,64,1,8192,0x800000};
    CGEventFlags flags=CGEventSourceFlagsState(kCGEventSourceStateHIDSystemState);
    unsigned mask=0;
    for(int i=0;i<9;i++) if(flags & bits[i]) mask|=1u<<i;
    return mask;
}
static int receive(Device device,const Prefix *p,int count,double timestamp,int frame) {
    if(done) return 0;
    frames++;
    int phase=0,id=0;
    float x=0,y=0;
    if(count<0 || count>32 || (count && !p)) phase=-1;
    else if(count>1) { multi++; phase=8; }
    else if(count) {
        phase=p->phase; id=p->path;
        if(phase<0 || phase>7) phase=-1;
        else {
            atomic_fetch_or(&phases,1<<phase);
            if(phase==3 || phase==4) {
                x=p->x; y=p->y;
                if(!(x>=0 && x<=1 && y>=0 && y<=1)) phase=-1;
                else valid++;
            }
        }
    }
    if(phase<0) invalid++;
    unsigned mask=modifiers();
    if(mask&1) right++;
    else if(right) released++;
    if(!probe) {
        // Atomic, nonblocking pipe writes. Never wait for the UI from a callback.
        static atomic_int occupancy=-1;
        if(mask) occupancy=-1;
        if(!mask) {
            // While inactive only send occupancy transitions, never a path.
            int live=phase==3 || phase==4 || phase==8 || phase<0;
            if(atomic_exchange(&occupancy,live)==live) return 0;
            phase=live ? 8 : 0;
            id=0; x=y=0;
        }
        char line[160];
        int n=snprintf(line,sizeof line,"%d %d %.7f %.7f %u %.9f\n",phase,id,x,y,mask,clock_gettime_nsec_np(CLOCK_UPTIME_RAW)/1e9);
        if(n<=0 || n>=sizeof line || write(stream,line,n)!=n) done=1;
    }
    return 0;
}
typedef struct {
    const char *model;
    const char *build;
} VerifiedTarget;
static const VerifiedTarget verified_targets[] = {
    {"Mac17,3", "26C91"},
};
static bool is_verified_target(const char *model, const char *build) {
    size_t count = sizeof(verified_targets) / sizeof(verified_targets[0]);
    for (size_t i = 0; i < count; i++) {
        if (!strcmp(model, verified_targets[i].model) &&
            !strcmp(build, verified_targets[i].build)) {
            return true;
        }
    }
    return false;
}
#define LOAD(name,type) __typeof__((type)0) name=(type)dlsym(handle,#name); if(!name){fprintf(stderr,"Missing " #name "\n");return 3;}
int main(int argc,char**argv) {
    bool allow_unverified=argc==2 && !strcmp(argv[1],"--probe-unverified");
    probe=allow_unverified || (argc==2 && !strcmp(argv[1],"--probe"));
    char model[128]={0}; size_t length=sizeof model;
    if(sysctlbyname("hw.model",model,&length,NULL,0)) return 2;
    char build[64]={0}; length=sizeof build;
    if(sysctlbyname("kern.osversion",build,&length,NULL,0)) return 2;
    if(!is_verified_target(model,build)) {
        if(!allow_unverified) {
            fprintf(stderr,"Unverified target model=%s build=%s. Developers can test read-only with --probe-unverified before adding to verified_targets.\n",model,build);
            return 2;
        }
        fprintf(stderr,"WARNING: Running read-only probe on unverified target model=%s build=%s. Do not stream until verified and added to verified_targets.\n",model,build);
    }
    void *handle=dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport",RTLD_LOCAL|RTLD_NOW);
    if(!handle) return 3;
    LOAD(MTDeviceCreateList,CFArrayRef(*)(void))
    LOAD(MTDeviceIsBuiltIn,bool(*)(Device))
    LOAD(MTDeviceIsAlive,bool(*)(Device))
    LOAD(MTDeviceIsRunning,bool(*)(Device))
    LOAD(MTRegisterContactFrameCallback,void(*)(Device,Callback))
    LOAD(MTUnregisterContactFrameCallback,void(*)(Device,Callback))
    LOAD(MTDeviceStart,int(*)(Device,int))
    LOAD(MTDeviceStop,int(*)(Device))
    CFArrayRef devices=MTDeviceCreateList();
    if(!devices) {fprintf(stderr,"no list\n");return 4;}
    if(probe) fprintf(stderr,"devices=%ld\n",CFArrayGetCount(devices));
    Device pad=NULL;
    for(CFIndex i=0;i<CFArrayGetCount(devices);i++){
        Device d=CFArrayGetValueAtIndex(devices,i);
        if(probe) fprintf(stderr,"alive=%d builtin=%d\n",MTDeviceIsAlive(d),MTDeviceIsBuiltIn(d));
        if(MTDeviceIsBuiltIn(d)){ if(pad) return 5; pad=d; }
    }
    if(!pad) return 4;
    signal(SIGTERM,finish); signal(SIGPIPE,SIG_IGN);
    if(!probe) {
        struct stat info;
        if(argc!=2 || strcmp(argv[1],"--stream") || fstat(1,&info) || !S_ISFIFO(info.st_mode)) return 7;
        stream=dup(1);
        if(stream<0 || !freopen("/dev/null","w",stdout) || fcntl(stream,F_SETFL,fcntl(stream,F_GETFL)|O_NONBLOCK)<0) return 7;
    }
    MTRegisterContactFrameCallback(pad,receive);
    int status=MTDeviceStart(pad,0);
    if(probe) fprintf(stderr,"start=%d alive=%d running=%d\n",status,MTDeviceIsAlive(pad),MTDeviceIsRunning(pad));
    if(!MTDeviceIsRunning(pad)) return 6;
    if(!probe) write(stream,"ready\n",6);
    pid_t parent=getppid();
    for(int tick=0;!done && (!probe || tick<240);tick++){
        usleep(250000);
        if(getppid()!=parent || !MTDeviceIsRunning(pad)) break;
    }
    done=1;
    MTUnregisterContactFrameCallback(pad,receive);
    MTDeviceStop(pad);
    if(probe) printf("frames=%d valid=%d multi=%d invalid=%d phases=%x right=%d afterRelease=%d stopped=%d\n",frames,valid,multi,invalid,phases,right,released,!MTDeviceIsRunning(pad));
    CFRelease(devices);
    return 0;
}

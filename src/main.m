// SPDX-License-Identifier: GPL-3.0-only
#import <Foundation/Foundation.h>
#import <IOKit/IOKitLib.h>
#import <os/log.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <spawn.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>
#include "policy.h"

#define MARKER "/private/var/db/local.displaylid.agent.active"
static volatile sig_atomic_t stopping;
static void stop(int signalNumber) {
    (void)signalNumber;
    stopping = 1;
}

static id property(io_object_t obj, NSString *key) {
    if (!obj)
        return nil;
    return CFBridgingRelease(
        IORegistryEntryCreateCFProperty(obj, (__bridge CFStringRef)key, kCFAllocatorDefault, 0));
}

static int flag(id value) {
    if (![value isKindOfClass:NSNumber.class])
        return -1;
    return [value boolValue] ? 1 : 0;
}

static bool hasMonitor(io_service_t device) {
    if (flag(property(device, @"external")) != 1)
        return false;
    NSDictionary *attributes = property(device, @"DisplayAttributes");
    if (![attributes isKindOfClass:NSDictionary.class])
        return false;
    NSDictionary *product = attributes[@"ProductAttributes"];
    return [product isKindOfClass:NSDictionary.class] && product[@"ProductID"] &&
           property(device, @"EDID UUID");
}

static bool externalLink(io_service_t device) {
    return [property(device, @"Location") isEqual:@"External"];
}

static int scan(const char *name, bool (*matches)(io_service_t)) {
    io_iterator_t iterator = 0;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching(name), &iterator) !=
        KERN_SUCCESS)
        return -1;
    int result = -1;
    io_service_t device;
    while ((device = IOIteratorNext(iterator))) {
        if (result < 0)
            result = 0;
        if (matches(device))
            result = 1;
        IOObjectRelease(device);
    }
    if (!IOIteratorIsValid(iterator))
        result = -1;
    IOObjectRelease(iterator);
    return result;
}

static int connected(void) {
    int monitor = scan("IOMobileFramebuffer", hasMonitor);
    return monitor == 1 ? scan("DCPAVServiceProxy", externalLink) : monitor;
}

static io_service_t service(const char *name) {
    return IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(name));
}

static int sleepDisabled(void) {
    io_service_t root = service("IOPMrootDomain");
    int value = flag(property(root, @"SleepDisabled"));
    if (root)
        IOObjectRelease(root);
    return value;
}

static Sample sample(uid_t owner) {
    struct stat st;
    io_service_t root = service("IOPMrootDomain");
    io_service_t battery = service("AppleSmartBattery");
    NSNumber *current = property(battery, @"CurrentCapacity");
    NSNumber *max = property(battery, @"MaxCapacity");
    int percent = -1;
    if ([current isKindOfClass:NSNumber.class] && [max isKindOfClass:NSNumber.class] &&
        max.intValue > 0 && current.intValue >= 0 && current.intValue <= max.intValue) {
        percent = (int)(100LL * current.intValue / max.intValue);
    }
    Sample s = {
        .external = connected(),
        .ac = flag(property(battery, @"ExternalConnected")),
        .battery = percent,
        .closed = flag(property(root, @"AppleClamshellState")),
        .disabled = flag(property(root, @"SleepDisabled")),
        .console = stat("/dev/console", &st) == 0 && st.st_uid == owner,
        .hot = NSProcessInfo.processInfo.thermalState >= NSProcessInfoThermalStateSerious,
    };
    if (root)
        IOObjectRelease(root);
    if (battery)
        IOObjectRelease(battery);
    return s;
}

// Never pass shell input to pmset. Bound its runtime so restoration can retry.
static bool runPM(Action action) {
    char *args[] = {"/usr/bin/pmset", "-a", "disablesleep", action == Inhibit ? "1" : "0", NULL};
    if (action == SleepNow) {
        args[1] = "sleepnow";
        args[2] = NULL;
    }
    char *env[] = {"PATH=/usr/bin:/bin:/usr/sbin:/sbin", NULL};
    pid_t pid;
    if (posix_spawn(&pid, args[0], NULL, NULL, args, env))
        return false;
    for (int i = 0; i < 50; i++) {
        int status;
        pid_t result = waitpid(pid, &status, WNOHANG);
        if (result == pid)
            return WIFEXITED(status) && WEXITSTATUS(status) == 0;
        if (result < 0 && errno != EINTR)
            return false;
        usleep(50000);
    }
    kill(pid, SIGKILL);
    while (waitpid(pid, NULL, 0) < 0 && errno == EINTR) {
    }
    return false;
}

static bool owned(void) { return access(MARKER, F_OK) == 0; }

static bool apply(Action action) {
    bool enable = action == Inhibit;
    if (enable && !owned()) {
        int fd = open(MARKER, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0600);
        if (fd < 0)
            return false;
        close(fd);
    }
    if (!owned())
        return false;
    // pmset can exit successfully even if the kernel flag did not change.
    runPM(action);
    for (int i = 0; i < 12; i++) {
        usleep(50000);
        if (sleepDisabled() == enable) {
            if (!enable && unlink(MARKER) != 0)
                return false;
            os_log(OS_LOG_DEFAULT, "DisplayLid SleepDisabled=%d", enable);
            return true;
        }
    }
    os_log_error(OS_LOG_DEFAULT, "DisplayLid could not verify SleepDisabled=%d", enable);
    return false;
}

static int serve(uid_t owner) {
    signal(SIGTERM, stop);
    signal(SIGINT, stop);
    signal(SIGHUP, stop);
    Policy policy = {0};
    while (!stopping) {
        @autoreleasepool {
            Sample s = sample(owner);
            switch (decide(&policy, s, owned())) {
            case Inhibit:
                if (!stopping && !apply(Inhibit))
                    apply(Restore);
                break;
            case Restore:
                apply(Restore);
                break;
            case SleepNow:
                if (!stopping && unpluggedWithLidClosed(sample(owner)))
                    runPM(SleepNow);
                break;
            case NoChange:
                break;
            }
        }
        if (!stopping)
            usleep(750000);
    }
    for (int attempt = 0; attempt < 3 && owned(); attempt++)
        apply(Restore);
    return owned() ? 1 : 0;
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc == 2 && strcmp(argv[1], "--status") == 0) {
            Sample s = sample(getuid());
            printf("external=%d ac=%d battery=%d lidClosed=%d hot=%d console=%d "
                   "eligible=%d sleepDisabled=%d owned=%d\n",
                   s.external, s.ac, s.battery, s.closed, s.hot, s.console, eligible(s), s.disabled,
                   owned());
            return 0;
        }
        if (argc == 3 && geteuid() == 0 && strcmp(argv[1], "--serve") == 0) {
            char *end = NULL;
            unsigned long uid = strtoul(argv[2], &end, 10);
            if (*end == '\0' && uid > 0 && uid < UINT32_MAX)
                return serve((uid_t)uid);
        }
        fprintf(stderr, "Usage: DisplayLid --status\n");
        return 64;
    }
}

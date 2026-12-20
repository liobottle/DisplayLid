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
static bool executePM(char *args[], char *output, size_t capacity) {
    char *env[] = {"PATH=/usr/bin:/bin:/usr/sbin:/sbin", NULL};
    pid_t pid;
    int fds[2] = {-1, -1};
    posix_spawn_file_actions_t files;
    if (posix_spawn_file_actions_init(&files)) return false;
    bool ok = !output || (pipe(fds) == 0 &&
        !posix_spawn_file_actions_adddup2(&files, fds[1], STDOUT_FILENO) &&
        !posix_spawn_file_actions_addclose(&files, fds[0]) &&
        !posix_spawn_file_actions_addclose(&files, fds[1]));
    ok = ok && !posix_spawn(&pid, args[0], &files, NULL, args, env);
    posix_spawn_file_actions_destroy(&files);
    if (fds[1] >= 0) close(fds[1]);
    if (!ok) {
        if (fds[0] >= 0) close(fds[0]);
        return false;
    }
    // pmset -g custom is a small report. Bound both wait time and output.
    for (int i = 0; i < 50; i++) {
        int status;
        pid_t result = waitpid(pid, &status, WNOHANG);
        if (result == pid) {
            ok = WIFEXITED(status) && WEXITSTATUS(status) == 0;
            if (output) {
                size_t n = 0;
                while (n < capacity - 1) {
                    ssize_t r = read(fds[0], output + n, capacity - n - 1);
                    if (r < 0 && errno == EINTR) continue;
                    if (r <= 0) { if (r < 0) ok = false; break; }
                    n += r;
                }
                output[n] = 0;
                close(fds[0]);
                if (n == capacity - 1) ok = false;
            }
            return ok;
        }
        if (result < 0 && errno != EINTR) {
            if (output) close(fds[0]);
            return false;
        }
        usleep(50000);
    }
    if (output) close(fds[0]);
    kill(pid, SIGKILL);
    while (waitpid(pid, NULL, 0) < 0 && errno == EINTR) {}
    return false;
}

#include "display.inc"

static bool runPM(Action action) {
    char *args[] = {"/usr/bin/pmset", "-a", "disablesleep", action == Inhibit ? "1" : "0", NULL};
    if (action == SleepNow) {
        args[1] = "sleepnow";
        args[2] = NULL;
    }
    return executePM(args, NULL, 0);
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
    unsigned refresh = 0;
    while (!stopping) {
        @autoreleasepool {
            Sample s = sample(owner);
            bool active = keepDisplayOn(s, modeForUser(owner, -1) == 1);
            if (!active || refresh == 0) {
                if (syncTimers(active)) {
                    refresh = active ? 19 : 0;
                } else {
                    os_log_error(OS_LOG_DEFAULT, "Could not verify display timers, will retry");
                    refresh = active ? 3 : 0;
                }
            } else refresh--;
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
    for (int i = 0; i < 3 && hasBackup(); i++) syncTimers(false);
    for (int attempt = 0; attempt < 3 && owned(); attempt++)
        apply(Restore);
    return owned() || hasBackup() ? 1 : 0;
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc == 2 && strcmp(argv[1], "--timers") == 0) {
            Timers t;
            if (!readTimers(&t)) return 1;
            printf("battery=%d ac=%d\n", t.battery, t.ac);
            return 0;
        }
        if (argc == 2 && geteuid() == 0 && strcmp(argv[1], "--restore-display") == 0)
            return syncTimers(false) ? 0 : 1;
        if (argc == 3 && strcmp(argv[1], "--display-mode") == 0) {
            int mode = !strcmp(argv[2], "never") ? 1 : !strcmp(argv[2], "keep") ? 0 : -1;
            return mode >= 0 && modeForUser(getuid(), mode) == mode ? 0 : 1;
        }
        if (argc == 2 && strcmp(argv[1], "--status") == 0) {
            Sample s = sample(getuid());
            printf("external=%d ac=%d battery=%d lidClosed=%d hot=%d console=%d "
                   "eligible=%d sleepDisabled=%d owned=%d displayMode=%d displayBackup=%d\n",
                   s.external, s.ac, s.battery, s.closed, s.hot, s.console, eligible(s), s.disabled,
                   owned(), modeForUser(getuid(), -1), hasBackup());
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

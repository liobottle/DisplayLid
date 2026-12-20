// SPDX-License-Identifier: GPL-3.0-only
#include "display.h"
#define DISPLAY_MODE "/private/var/db/local.displaylid.agent.mode"
#define DISPLAY_BACKUP @"/private/var/db/local.displaylid.agent.timers"

// The installer creates this one-byte file in a root-controlled directory.
// The desktop app never passes shell commands or arbitrary values to the daemon.
static int modeForUser(uid_t owner, int update) {
    int fd = open(DISPLAY_MODE, (update < 0 ? O_RDONLY : O_RDWR) | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0) return -1;
    struct stat st;
    int mode = -1;
    char c;
    if (fstat(fd, &st) == 0 && S_ISREG(st.st_mode) && st.st_uid == owner && st.st_size == 1) {
        if (update >= 0 && pwrite(fd, update ? "1" : "0", 1, 0) != 1) {
            close(fd);
            return -1;
        }
        if (pread(fd, &c, 1, 0) == 1 && (c == '0' || c == '1')) mode = c - '0';
    }
    close(fd);
    return mode;
}

static bool readTimers(Timers *t) {
    char *args[] = {"/usr/bin/pmset", "-g", "custom", NULL};
    char buffer[16384];
    return executePM(args, buffer, sizeof buffer) && parseTimers(buffer, t);
}

static bool writeTimer(bool battery, int value) {
    char minutes[16];
    snprintf(minutes, sizeof minutes, "%d", value);
    char *args[] = {"/usr/bin/pmset", battery ? "-b" : "-c", "displaysleep", minutes, NULL};
    return executePM(args, NULL, 0);
}

static bool saveTimers(Timers timers) {
    NSData *data = [NSData dataWithBytes:&timers length:sizeof timers];
    return [data writeToFile:DISPLAY_BACKUP options:NSDataWritingAtomic error:nil];
}

static bool clearTimers(void) {
    return unlink(DISPLAY_BACKUP.fileSystemRepresentation) == 0;
}

static bool hasBackup(void) {
    return access(DISPLAY_BACKUP.fileSystemRepresentation, F_OK) == 0;
}

static bool syncTimers(bool active) {
    static const TimerIO io = {readTimers, saveTimers, writeTimer, clearTimers};
    Timers saved;
    bool pending = hasBackup();
    if (pending) {
        NSData *data = [NSData dataWithContentsOfFile:DISPLAY_BACKUP];
        if (data.length != sizeof saved) return false;
        [data getBytes:&saved length:sizeof saved];
        if (saved.battery < 0 || saved.ac < 0) return false;
    }
    return reconcileTimers(&io, active, pending ? &saved : NULL);
}

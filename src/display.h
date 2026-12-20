// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <stdbool.h>
#include <string.h>
#include <stdio.h>
#include <limits.h>
#include "policy.h"

typedef struct { int battery, ac; } Timers;

static inline bool keepDisplayOn(Sample s, bool never) {
    // A separate policy, independent of lid state and which supply is active.
    return never && s.console && s.external == 1;
}

// Only accept both named profiles. A missing setting must never be guessed.
static inline bool parseTimers(char *text, Timers *timers) {
    *timers = (Timers){-1, -1};
    int *field = NULL;
    char *rest = NULL;
    for (char *line = strtok_r(text, "\n", &rest); line; line = strtok_r(NULL, "\n", &rest)) {
        if (!strcmp(line, "Battery Power:")) field = &timers->battery;
        else if (!strcmp(line, "AC Power:")) field = &timers->ac;
        else if (line[strlen(line)-1] == ':') field = NULL;
        else if (field) {
            long long value;
            char extra;
            if (sscanf(line, " displaysleep %lld %c", &value, &extra) == 1) {
                if (*field != -1 || value < 0 || value > INT_MAX) return false;
                *field = (int)value;
            }
        }
    }
    return timers->battery >= 0 && timers->ac >= 0;
}

typedef struct {
    bool (*read)(Timers *);
    bool (*save)(Timers);
    bool (*write)(bool, int);
    bool (*clear)(void);
} TimerIO;

// Persist both originals before changing either. A crash or a failed write
// leaves the snapshot available. Never revert a nonzero manual adjustment.
static inline bool reconcileTimers(const TimerIO *io, bool active, const Timers *saved) {
    if (!active && !saved) return true;
    Timers current;
    if (!io->read(&current)) return false;
    Timers original = saved ? *saved : current;
    if (current.battery) original.battery = current.battery;
    if (current.ac) original.ac = current.ac;
    Timers wanted = active ? (Timers){0, 0} : original;
    if (active && (!saved || original.battery != saved->battery || original.ac != saved->ac))
        if (!io->save(original)) return false;
    if (wanted.battery != current.battery || wanted.ac != current.ac) {
        if (wanted.battery != current.battery) io->write(true, wanted.battery);
        if (wanted.ac != current.ac) io->write(false, wanted.ac);
        if (!io->read(&current) || current.battery != wanted.battery || current.ac != wanted.ac)
            return false;
    }
    return active || io->clear();
}

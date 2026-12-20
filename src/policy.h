// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <stdbool.h>

// Hardware flags use -1 for unknown. Only positive evidence can arm the service.
typedef struct {
    int external, ac, battery, closed, disabled;
    bool console, hot;
} Sample;

typedef enum { NoChange, Inhibit, Restore, SleepNow } Action;
typedef struct {
    bool confirmingRemoval;
    unsigned misses;
} Policy;

static inline bool eligible(Sample s) {
    return s.console && s.external == 1 && s.ac == 0 && s.battery > 5 && s.battery <= 100 &&
           !s.hot && s.closed >= 0 && s.disabled >= 0;
}

static inline bool unpluggedWithLidClosed(Sample s) {
    return s.console && s.external == 0 && s.closed == 1 && s.disabled == 0;
}

// The root-owned marker survives crashes. Never clear an unrelated sleep override.
static inline Action decide(Policy *p, Sample s, bool owned) {
    if (eligible(s)) {
        *p = (Policy){0};
        return s.disabled == 0 ? Inhibit : NoChange;
    }
    if (owned) {
        *p = (Policy){.confirmingRemoval = true};
        return Restore;
    }

    // Restoring the flag may not put a closed Mac to sleep by itself.
    // Require two consecutive samples after releasing our own override.
    if (p->confirmingRemoval && unpluggedWithLidClosed(s)) {
        if (++p->misses < 2)
            return NoChange;
        *p = (Policy){0};
        return SleepNow;
    }
    *p = (Policy){0};
    return NoChange;
}

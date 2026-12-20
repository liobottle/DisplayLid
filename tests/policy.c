// SPDX-License-Identifier: GPL-3.0-only
#include "policy.h"
#include <assert.h>
#include <stdio.h>

static void scenarios(void) {
    Policy p = {0};
    Sample s = {.external = 1, .battery = 80, .console = true};
    assert(decide(&p, s, false) == Inhibit);
    s.disabled = 1;
    s.closed = 1;
    assert(decide(&p, s, true) == NoChange);
    s.external = 0;
    assert(decide(&p, s, true) == Restore);
    s.disabled = 0;
    assert(decide(&p, s, false) == NoChange);
    assert(decide(&p, s, false) == SleepNow);
    assert(decide(&p, s, false) == NoChange);

    // Restart with a stale marker. Reconnecting cancels the pending sleep.
    p = (Policy){0};
    s.disabled = 1;
    assert(decide(&p, s, true) == Restore);
    s.disabled = 0;
    assert(decide(&p, s, false) == NoChange);
    s.external = 1;
    assert(decide(&p, s, false) == Inhibit);
    s.external = 0;
    assert(decide(&p, s, false) == NoChange);
    assert(decide(&p, s, false) == NoChange);

    // Opening the lid before the second sample cancels explicit sleep.
    assert(decide(&p, s, true) == Restore);
    assert(decide(&p, s, false) == NoChange);
    s.closed = 0;
    assert(decide(&p, s, false) == NoChange);
    s.closed = 1;
    assert(decide(&p, s, false) == NoChange);

    // Another app's global override must survive a connection cycle.
    s.disabled = 1;
    s.external = 1;
    assert(decide(&p, s, false) == NoChange);
    s.external = 0;
    assert(decide(&p, s, false) == NoChange);
}

int main(void) {
    scenarios();
    unsigned count = 0;
    for (int screen = -1; screen <= 1; screen++)
    for (int ac = -1; ac <= 1; ac++)
    for (int lid = -1; lid <= 1; lid++)
    for (int user = 0; user <= 1; user++)
    for (int hot = 0; hot <= 1; hot++)
    for (int pct = -1; pct <= 101; pct++)
    for (int disabled = -1; disabled <= 1; disabled++) {
        Sample s = {screen, ac, pct, lid, disabled, user, hot};
        bool expected = screen == 1 && !ac && user && !hot && pct >= 6 && pct <= 100 &&
                        lid != -1 && disabled != -1;
        assert(eligible(s) == expected);
        Policy p = {0};
        assert(decide(&p, s, false) == (expected && !disabled ? Inhibit : NoChange));
        assert(decide(&p, s, true) == (!expected ? Restore : disabled ? NoChange : Inhibit));
        count++;
    }
    printf("Passed %u input combinations and transition scenarios.\n", count);
}

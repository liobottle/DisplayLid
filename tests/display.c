// SPDX-License-Identifier: GPL-3.0-only
#include "display.h"
#include <assert.h>
static Timers values, snapshot;
static bool saved, refuseSave, refuseWrite, refuseRead;
static int writes, reads;
static bool readBoth(Timers *t) { reads++; *t = values; return !refuseRead; }
static bool save(Timers t) {
    if (refuseSave) return false;
    saved = true;
    snapshot = t;
    return true;
}
static bool writeOne(bool battery, int n) {
    assert(saved);
    writes++;
    if (battery) values.battery = n;
    else if (refuseWrite) return false;
    else values.ac = n;
    return true;
}
static bool clear(void) { saved = false; return true; }
static bool syncDisplay(bool active) {
    const TimerIO io = {readBoth, save, writeOne, clear};
    return reconcileTimers(&io, active, saved ? &snapshot : NULL);
}
int main(void) {
    Timers t;
    char valid[] = "Battery Power:\n sleep 1\n displaysleep   2\nAC Power:\n displaysleep 60\nUPS Power:\n displaysleep 7\n";
    char partial[] = "AC Power:\n displaysleep 60\n";
    char invalid[] = "Battery Power:\n displaysleep -1\nAC Power:\n displaysleep 60\n";
    assert(parseTimers(valid,&t) && t.battery == 2 && t.ac == 60);
    assert(!parseTimers(partial,&t) && !parseTimers(invalid,&t));
    for (int ac = 0; ac <= 1; ac++) for (int lid = 0; lid <= 1; lid++) {
        Sample s = {.ac=ac,.closed=lid,.battery=84,.external=1,.console=true};
        assert(!keepDisplayOn(s,false) && keepDisplayOn(s,true));
        assert(eligible(s) == !ac);
        s.console = false;
        assert(!keepDisplayOn(s,true));
        s.console = true;
        for (int screen = -1; screen <= 0; screen++) {
            s.external = screen;
            assert(!keepDisplayOn(s,true));
        }
    }
    assert(syncDisplay(false) && !writes && !reads);
    for (int b=0; b<=2; b+=2) for (int a=0; a<=60; a+=60) {
        values = (Timers){b,a};
        assert(syncDisplay(true) && !values.ac && !values.battery && saved);
        int count = writes;
        assert(syncDisplay(true) && writes == count);
        assert(syncDisplay(false) && !saved && values.battery == b && values.ac == a);
    }
    refuseRead = true;
    assert(!syncDisplay(true) && !saved);
    refuseRead = false; refuseSave = true;
    assert(!syncDisplay(true) && !saved && values.battery == 2 && values.ac == 60);
    refuseSave = false; refuseWrite = true;
    assert(!syncDisplay(true) && saved && values.battery == 0 && values.ac == 60);
    assert(syncDisplay(false) && values.battery == 2 && !saved);
    refuseWrite = false;
    assert(syncDisplay(true));
    refuseWrite = true;
    assert(!syncDisplay(false) && saved && values.ac == 0);
    refuseWrite = false;
    assert(syncDisplay(false) && values.battery == 2 && values.ac == 60 && !saved);
    assert(syncDisplay(true));
    values.battery = 10;
    assert(syncDisplay(true) && values.battery == 0 && snapshot.battery == 10);
    values.ac = 20;
    assert(syncDisplay(false) && values.battery == 10 && values.ac == 20 && !saved);
    puts("Display timer policy, parsing, no-op, restoration, manual changes and retry tests passed.");
}

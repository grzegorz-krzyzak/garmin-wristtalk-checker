// SPDX-License-Identifier: Apache-2.0
import Toybox.Lang;
import Toybox.System;
import Toybox.Test;
import Toybox.Time;

// The memory at the test's peak: the app's objects, the photos' rows and the longest recording (8 s of
// Ogg/Opus 16 kHz, about 2 kB a second - 32 kB with a margin). The numbers go to the report; the test fails only
// past half of this watch's memory (the instruction's limit for a closer look)
(:test)
function memoryAtThePeakIsUnderHalf(logger as Test.Logger) as Boolean {
    var stats = System.getSystemStats();
    var before = stats.usedMemory;
    var flow = new Flow();
    var screens = new Screens();
    var audio = new [32768]b;
    var r = lteAnswered(200);
    r.plan = "Yes";
    var pages = screens.photoPages(Summary.groups(OUTCOME_READY, r), Summary.stamp(Time.now()));
    stats = System.getSystemStats();
    logger.debug("memory: used " + stats.usedMemory + " of " + stats.totalMemory + " (the peak's objects "
        + (stats.usedMemory - before) + ")");
    Test.assert(stats.usedMemory < stats.totalMemory / 2);
    Test.assert(flow != null && audio.size() > 0 && pages.size() > 0);
    return true;
}

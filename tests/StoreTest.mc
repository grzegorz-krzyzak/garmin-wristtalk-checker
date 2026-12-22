// SPDX-License-Identifier: Apache-2.0
import Toybox.Lang;
import Toybox.Test;

// The kept result: the app opened again shows the same photos

(:test)
function theResultComesBackAsSaved(logger as Test.Logger) as Boolean {
    var r = lteAnswered(200);
    r.plan = "Don't know";
    r.done = true;
    Store.save(OUTCOME_UNCONFIRMED, STEP_PHOTOS, r, 1766150000);
    var kept = Store.load() as Dictionary;
    Test.assertEqual(kept["outcome"], OUTCOME_UNCONFIRMED);
    Test.assertEqual(kept["step"], STEP_PHOTOS);
    Test.assertEqual(kept["at"], 1766150000);
    var back = Store.lteOf(kept);
    Test.assertEqual(back.headline(), r.headline());
    Test.assertEqual(back.details().toString(), r.details().toString());
    Test.assertEqual(back.planLine(), r.planLine());
    Test.assert(back.done);
    Store.clear();
    Test.assert(Store.load() == null);
    return true;
}

(:test)
function theNotProvenReasonSurvives(logger as Test.Logger) as Boolean {
    var r = lteAnswered(200);
    r.saw(true, r.WIFI_CONNECTED);
    Store.save(OUTCOME_READY, STEP_LTE, r, 0);
    var back = Store.lteOf(Store.load() as Dictionary);
    Test.assertEqual(back.headline(), "LTE: not proven (phone connected)");
    Test.assertEqual(back.wifi, back.WIFI_CONNECTED);
    Store.clear();
    return true;
}

(:test)
function nothingKeptIsNull(logger as Test.Logger) as Boolean {
    Store.clear();
    Test.assert(Store.load() == null);
    return true;
}

// The sound is never kept: what is saved holds no bytes - the result's words and numbers only
(:test)
function nothingSavedIsSound(logger as Test.Logger) as Boolean {
    var r = lteAnswered(200);
    r.plan = "No";
    Store.save(OUTCOME_READY, STEP_PHOTOS, r, 1);
    var kept = Store.load() as Dictionary;
    var values = kept.values();
    for (var i = 0; i < values.size(); i++) {
        var v = values[i];
        Test.assert(v == null || v instanceof Number || v instanceof Boolean || v instanceof String);
    }
    Store.clear();
    return true;
}

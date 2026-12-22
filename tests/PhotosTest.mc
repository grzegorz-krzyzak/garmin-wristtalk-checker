// SPDX-License-Identifier: Apache-2.0
import Toybox.Lang;
import Toybox.Test;
import Toybox.Time;

// The photos on this watch's screen (tools/check.sh runs the tests on each screen group's watch)

function photosOf(lte as LteResult) as Array<Array<Number> > {
    var screens = new Screens();
    return screens.photoPages(Summary.groups(OUTCOME_READY, lte), Summary.stamp(Time.now()));
}

(:test)
function noLteIsOnePhoto(logger as Test.Logger) as Boolean {
    var r = new LteResult();
    r.done = true;
    Test.assertEqual(photosOf(r).size(), 1);
    return true;
}

(:test)
function lteNeverTakesMoreThanThreePhotos(logger as Test.Logger) as Boolean {
    var works = lteAnswered(200);
    works.plan = "Yes";
    var fails = lteAnswered(200);
    fails.http = null;
    fails.errorCode = 2;
    fails.plan = "No";
    Test.assert(photosOf(works).size() <= 2);
    Test.assert(photosOf(fails).size() <= 2);
    return true;
}

(:test)
function everyGroupIsOnExactlyOnePhoto(logger as Test.Logger) as Boolean {
    var r = lteAnswered(200);
    r.plan = "No";
    var pages = photosOf(r);
    var seen = 0;
    for (var p = 0; p < pages.size(); p++) {
        Test.assert(pages[p].size() > 0);
        for (var i = 0; i < pages[p].size(); i++) {
            Test.assertEqual(pages[p][i], seen);
            seen++;
        }
    }
    Test.assertEqual(seen, Summary.groups(OUTCOME_READY, r).size());
    return true;
}

(:test)
function worksItsProofAndThePlanAreOneGroup(logger as Test.Logger) as Boolean {
    var r = lteAnswered(200);
    r.plan = "Yes";
    var groups = Summary.groups(OUTCOME_READY, r);
    var lte = groups[groups.size() - 1];
    Test.assertEqual(lte[0][0], "LTE: works");
    Test.assertEqual(lte[2][0], "Wi-Fi: not connected");
    Test.assertEqual(lte[3][0], "inReach plan (said): Yes");
    return true;
}

(:test)
function notProvenIsShownLikeWorks(logger as Test.Logger) as Boolean {
    var r = lteAnswered(200);
    r.saw(false, r.WIFI_CONNECTED);
    r.plan = "Don't know";
    Test.assert(photosOf(r).size() <= 2);
    var groups = Summary.groups(OUTCOME_UNCONFIRMED, r);
    Test.assertEqual(groups[1][0][0], "Sound: not confirmed");
    Test.assertEqual(groups[2][0][0], "LTE: not proven (Wi-Fi connected)");
    Test.assertEqual(groups[2][2][0], "Wi-Fi: connected");
    return true;
}

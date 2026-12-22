// SPDX-License-Identifier: Apache-2.0
import Toybox.Lang;
import Toybox.Test;

// The course screen by screen (no sound: SoundTest's flags set as the watch would leave them)

(:test)
function afterNoTheRetryStartsWithThePhraseAndEndsWithTheQuestion(logger as Test.Logger) as Boolean {
    Store.clear();
    var flow = new Flow();
    flow.screen = SCREEN_TEST;
    flow.onSoundDone();                       // the first test played
    Test.assertEqual(flow.screen, SCREEN_QUESTION);
    flow.onHeard(false);
    Test.assertEqual(flow.screen, SCREEN_NOT_HEARD);
    flow.start();                             // START on "Didn't hear it?": the phrase, the microphone still off
    Test.assertEqual(flow.screen, SCREEN_PROMPT);
    Test.assert(!flow.sound.recording);
    flow.screen = SCREEN_TEST;
    flow.onSoundDone();                       // the retry played without errors: asked again
    Test.assertEqual(flow.screen, SCREEN_QUESTION);
    flow.onHeard(false);
    Test.assertEqual(flow.screen, SCREEN_VERDICT);
    Test.assertEqual(flow.outcome, OUTCOME_UNCONFIRMED);
    Store.clear();
    return true;
}

(:test)
function theCourseYesAfterTheRetryIsReady(logger as Test.Logger) as Boolean {
    Store.clear();
    var flow = new Flow();
    flow.onSoundDone();
    flow.onHeard(false);
    flow.onSoundDone();
    flow.onHeard(true);
    Test.assertEqual(flow.outcome, OUTCOME_READY);
    Store.clear();
    return true;
}

(:test)
function aPlaybackErrorInTheRetryIsCantPlay(logger as Test.Logger) as Boolean {
    Store.clear();
    var flow = new Flow();
    flow.onSoundDone();
    flow.onHeard(false);
    flow.sound.playOk = false;
    flow.onSoundDone();
    Test.assertEqual(flow.screen, SCREEN_VERDICT);
    Test.assertEqual(flow.outcome, OUTCOME_CANT_PLAY);
    Store.clear();
    return true;
}

(:test)
function theEndKeepsNothing(logger as Test.Logger) as Boolean {
    var flow = new Flow();
    flow.screen = SCREEN_PHOTOS;
    flow.page = 0;
    flow.pages = 1;
    Store.save(OUTCOME_READY, STEP_PHOTOS, flow.lte.result, 0);
    flow.start();
    Test.assertEqual(flow.screen, SCREEN_THANKS);
    Test.assert(Store.load() == null);
    Test.assert(!flow.back());                // BACK closes the app
    return true;
}

// The result is kept only while "Help us" is under way
(:test)
function theVerdictAloneKeepsNothing(logger as Test.Logger) as Boolean {
    Store.clear();
    var flow = new Flow();
    flow.onSoundDone();
    flow.onHeard(true);
    Test.assertEqual(flow.screen, SCREEN_VERDICT);
    Test.assert(Store.load() == null);
    return true;
}

(:test)
function helpUsKeepsTheResultAndBackOnItsFirstScreenClosesTheApp(logger as Test.Logger) as Boolean {
    Store.clear();
    var flow = new Flow();
    flow.onSoundDone();
    flow.onHeard(true);
    flow.start();                             // "Help us" begins
    Test.assertEqual(flow.screen, SCREEN_HELP);
    var kept = Store.load() as Dictionary;
    Test.assertEqual(kept["step"], STEP_HELP);
    Test.assertEqual(kept["outcome"], OUTCOME_READY);
    // Opened again: asked, and "yes" goes back to "Help us"
    var again = new Flow();
    again.begin();
    Test.assertEqual(again.screen, SCREEN_RESUME);
    again.onResume(true);
    Test.assertEqual(again.screen, SCREEN_HELP);
    Test.assertEqual(again.outcome, OUTCOME_READY);
    Test.assert(!again.back());               // BACK on the first "Help us" screen closes the app
    Test.assertEqual((Store.load() as Dictionary)["step"], STEP_HELP);   // and keeps the result for coming back
    Store.clear();
    return true;
}

(:test)
function aNewTestDropsAnEarlierResult(logger as Test.Logger) as Boolean {
    var flow = new Flow();
    Store.save(OUTCOME_READY, STEP_PHOTOS, flow.lte.result, 0);
    flow.screen = SCREEN_INTRO;
    flow.start();
    Test.assert(Store.load() == null);
    return true;
}

(:test)
function noToResumeDropsTheResult(logger as Test.Logger) as Boolean {
    var flow = new Flow();
    Store.save(OUTCOME_READY, STEP_LTE, flow.lte.result, 0);
    flow.begin();
    Test.assertEqual(flow.screen, SCREEN_RESUME);
    flow.onResume(false);
    Test.assertEqual(flow.screen, SCREEN_INTRO);
    Test.assert(Store.load() == null);
    return true;
}

// SPDX-License-Identifier: Apache-2.0
import Toybox.Lang;
import Toybox.Test;

// The verdict's decision table, a test per path

(:test)
function aFormatTheWatchCannotRecordIsCantRecord(logger as Test.Logger) as Boolean {
    Test.assertEqual(Verdict.decide(false, true, true, [] as Array<Boolean>), OUTCOME_CANT_RECORD);
    return true;
}

(:test)
function aRecordingErrorIsCantRecord(logger as Test.Logger) as Boolean {
    Test.assertEqual(Verdict.decide(true, false, true, [] as Array<Boolean>), OUTCOME_CANT_RECORD);
    return true;
}

(:test)
function aPlaybackErrorIsCantPlay(logger as Test.Logger) as Boolean {
    Test.assertEqual(Verdict.decide(true, true, false, [] as Array<Boolean>), OUTCOME_CANT_PLAY);
    return true;
}

(:test)
function noErrorsAsksTheUser(logger as Test.Logger) as Boolean {
    Test.assertEqual(Verdict.decide(true, true, true, [] as Array<Boolean>), OUTCOME_ASK);
    return true;
}

(:test)
function yesIsReady(logger as Test.Logger) as Boolean {
    Test.assertEqual(Verdict.decide(true, true, true, [true]), OUTCOME_READY);
    return true;
}

(:test)
function noOnceRetries(logger as Test.Logger) as Boolean {
    Test.assertEqual(Verdict.decide(true, true, true, [false]), OUTCOME_RETRY);
    return true;
}

(:test)
function yesAfterTheRetryIsReady(logger as Test.Logger) as Boolean {
    Test.assertEqual(Verdict.decide(true, true, true, [false, true]), OUTCOME_READY);
    return true;
}

(:test)
function noAfterTheRetryIsUnconfirmedNeverCantRun(logger as Test.Logger) as Boolean {
    Test.assertEqual(Verdict.decide(true, true, true, [false, false]), OUTCOME_UNCONFIRMED);
    return true;
}

(:test)
function anErrorInTheRetryWinsOverTheAnswers(logger as Test.Logger) as Boolean {
    Test.assertEqual(Verdict.decide(true, true, false, [false]), OUTCOME_CANT_PLAY);
    return true;
}

(:test)
function onlyReadyAndUnconfirmedLeadToHelpUs(logger as Test.Logger) as Boolean {
    Test.assert(Verdict.helpsUs(OUTCOME_READY));
    Test.assert(Verdict.helpsUs(OUTCOME_UNCONFIRMED));
    Test.assert(!Verdict.helpsUs(OUTCOME_CANT_RECORD));
    Test.assert(!Verdict.helpsUs(OUTCOME_CANT_PLAY));
    Test.assert(!Verdict.isFinal(OUTCOME_ASK));
    Test.assert(!Verdict.isFinal(OUTCOME_RETRY));
    return true;
}

// The test's course as Flow runs it: the first test, "No", the retry - after the retry has played the user is
// asked again (it showed "can't run" on the fēnix 8, 2026-12-19)
(:test)
function theRetryThatPlayedAsksAgain(logger as Test.Logger) as Boolean {
    var answers = [] as Array<Boolean>;
    Test.assertEqual(Verdict.afterPlayback(true, true, true), OUTCOME_ASK);
    answers.add(false);
    Test.assertEqual(Verdict.decide(true, true, true, answers), OUTCOME_RETRY);
    // The retry played without errors: the question, not a verdict
    Test.assertEqual(Verdict.afterPlayback(true, true, true), OUTCOME_ASK);
    answers.add(true);
    Test.assertEqual(Verdict.decide(true, true, true, answers), OUTCOME_READY);
    return true;
}

(:test)
function theRetryThatFailsIsCantRun(logger as Test.Logger) as Boolean {
    Test.assertEqual(Verdict.afterPlayback(true, true, false), OUTCOME_CANT_PLAY);
    Test.assertEqual(Verdict.afterPlayback(true, false, true), OUTCOME_CANT_RECORD);
    return true;
}

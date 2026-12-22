// SPDX-License-Identifier: Apache-2.0
import Toybox.Lang;

enum Outcome {
    OUTCOME_ASK,           // the test went through without the watch's errors: ask "Did you hear yourself?"
    OUTCOME_RETRY,         // "No" once: "Didn't hear it?", then the test again
    OUTCOME_READY,         // "Yes"
    OUTCOME_UNCONFIRMED,   // "No" after the retry: the watch reported nothing, the user heard nothing
    OUTCOME_CANT_RECORD,   // the watch cannot record in WristTalk's format, or its recording failed
    OUTCOME_CANT_PLAY      // the watch reported a playback error
}

//! The verdict's decision table - the only place that decides it.
//! "Can't run" comes only from an error the watch reported, never from the user's answer: the answer can
//! only confirm the sound or leave it unconfirmed.
module Verdict {

    const RETRIES = 1;   // "No", "Didn't hear it?", the test once more - then the answer stands

    //! `formatOk`: Audio.Capture.isFormatSupported for WristTalk's format; `recordOk` / `playOk`: the watch
    //! reported no error recording / playing; `answers`: "Did you hear yourself?" so far, the last one last
    function decide(formatOk as Boolean, recordOk as Boolean, playOk as Boolean, answers as Array<Boolean>) as Outcome {
        if (!formatOk || !recordOk) {
            return OUTCOME_CANT_RECORD;
        }
        if (!playOk) {
            return OUTCOME_CANT_PLAY;
        }
        if (answers.size() == 0) {
            return OUTCOME_ASK;
        }
        if (answers[answers.size() - 1]) {
            return OUTCOME_READY;
        }
        return answers.size() <= RETRIES ? OUTCOME_RETRY : OUTCOME_UNCONFIRMED;
    }

    //! A test (the first or the retry) has just played: the watch's errors decide, else the user is asked - the
    //! answers so far do not count here (counting the first "No" made the retry's end a "retry", which the verdict
    //! screen drew as "can't run" - found on the fēnix 8, 2026-12-19)
    function afterPlayback(formatOk as Boolean, recordOk as Boolean, playOk as Boolean) as Outcome {
        return decide(formatOk, recordOk, playOk, [] as Array<Boolean>);
    }

    //! A final verdict - the test is over (READY, UNCONFIRMED, CANT_*)
    function isFinal(outcome as Outcome) as Boolean {
        return outcome != OUTCOME_ASK && outcome != OUTCOME_RETRY;
    }

    //! "Help us" follows the verdict - not after "can't run": such a watch is never added to WristTalk
    function helpsUs(outcome as Outcome) as Boolean {
        return outcome == OUTCOME_READY || outcome == OUTCOME_UNCONFIRMED;
    }
}

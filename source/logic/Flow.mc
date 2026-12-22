// SPDX-License-Identifier: Apache-2.0
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

enum Screen {
    SCREEN_INTRO,        // what the test does, START begins
    SCREEN_PROMPT,       // "Press START and say:" over the phrase
    SCREEN_TEST,         // recording (START ends it), then playing back - SoundTest tells which
    SCREEN_QUESTION,     // "Did you hear yourself?" - the watch's own yes / no over the test's screen
    SCREEN_NOT_HEARD,    // "Didn't hear it?" - START retries
    SCREEN_VERDICT,
    SCREEN_HELP,         // "Help us" begins
    SCREEN_PHOTO1,       // what photo 1 is - the NEXT screen
    SCREEN_GRID,         // photo 1: the clean grid, the microphone on
    SCREEN_LTE_PREP,     // waiting for the phone (and the watch's Wi-Fi where connected) to go
    SCREEN_LTE_PLAN,     // "inReach plan?" - the watch's own menu
    SCREEN_LTE_CHECK,    // the test, with its countdown
    SCREEN_PHOTOS,       // photo 2, 3, ... - `page`
    SCREEN_THANKS,
    SCREEN_RESUME        // "Continue where you left off?" - the watch's own yes / no at the start
}

enum Ask {
    ASK_HEARD,
    ASK_PLAN,
    ASK_RESUME
}

//! What the app does, screen by screen: START goes on, BACK goes back. Knows
//! nothing about drawing; the view draws `screen` and puts up the watch's own questions when `ask` says so.
class Flow {

    var screen as Screen = SCREEN_INTRO;
    var outcome as Outcome = OUTCOME_ASK;
    var answers as Array<Boolean> = [] as Array<Boolean>;
    var page as Number = 0;          // of the photos after the grid
    var pages as Number = 1;         // how many - the view sets it (it depends on the screen)
    var at as Number = 0;            // when the verdict came (the photos' date)
    var sound as SoundTest;
    var lte as LteTest;
    var gridMic as Recorder = new Recorder();

    //! The view: put up the watch's own question or menu
    var ask as Method(kind as Ask) as Void or Null = null;

    function initialize() {
        sound = new SoundTest(method(:onSoundDone));
        lte = new LteTest(method(:changed), method(:onLteReady), method(:onLteDone));
    }

    //! The app opens: in the middle of "Help us" it asks whether to go on
    function begin() as Void {
        var kept = Store.load();
        if (kept != null && kept["step"] != null && kept["step"] != STEP_NONE) {
            go(SCREEN_RESUME);
            askFor(ASK_RESUME);
        } else {
            go(SCREEN_INTRO);
        }
    }

    //! "Continue where you left off?" - yes: the LTE test still to do, or the photos; no: from the start
    function onResume(yes as Boolean) as Void {
        var kept = Store.load();
        if (!yes || kept == null) {
            Store.clear();
            go(SCREEN_INTRO);
            return;
        }
        outcome = kept["outcome"] as Outcome;
        at = kept["at"] as Number;
        lte.result = Store.lteOf(kept);
        if (kept["step"] == STEP_HELP) {
            go(SCREEN_HELP);
        } else if (kept["step"] == STEP_LTE && lte.result.hasLte && !lte.result.done) {
            go(SCREEN_LTE_PREP);
            lte.prepare();
        } else {
            page = 0;
            go(SCREEN_PHOTOS);
        }
    }

    //! START
    function start() as Void {
        if (screen == SCREEN_INTRO) {
            // A new test: nothing of an earlier one kept
            Store.clear();
            answers = [] as Array<Boolean>;
            if (!sound.checkFormat()) {
                verdict(OUTCOME_CANT_RECORD);
            } else {
                go(SCREEN_PROMPT);
            }
        } else if (screen == SCREEN_NOT_HEARD) {
            // The retry starts as the test did: the phrase first, the microphone on the next START
            go(SCREEN_PROMPT);
        } else if (screen == SCREEN_PROMPT) {
            go(SCREEN_TEST);
            sound.startRecording();
        } else if (screen == SCREEN_TEST && sound.recording) {
            sound.finish();
            changed();
        } else if (screen == SCREEN_VERDICT && Verdict.helpsUs(outcome)) {
            // "Help us" begins: from here the result is kept, so the tester may leave and come back
            Store.save(outcome, STEP_HELP, lte.result, at);
            go(SCREEN_HELP);
        } else if (screen == SCREEN_HELP) {
            go(SCREEN_PHOTO1);
        } else if (screen == SCREEN_PHOTO1) {
            showGrid();
        } else if (screen == SCREEN_GRID) {
            gridMic.stop();
            if (!lte.result.hasLte) {
                lte.tryWithout();
                photos();
            } else {
                Store.save(outcome, STEP_LTE, lte.result, at);
                go(SCREEN_LTE_PREP);
                lte.prepare();
            }
        } else if (screen == SCREEN_PHOTOS) {
            if (page < pages - 1) {
                page++;
                changed();
            } else {
                // The end: nothing kept - the app opened again starts from the intro
                Store.clear();
                go(SCREEN_THANKS);
            }
        } else if (screen == SCREEN_THANKS) {
            // START closes the app, as BACK does: nothing more to do
            System.exit();
        }
    }

    //! BACK: false - the app closes (the intro, the verdict, "Help us" begun - its result kept for "Continue where
    //! you left off?" - and the end); else one screen back
    function back() as Boolean {
        if (screen == SCREEN_INTRO || screen == SCREEN_VERDICT || screen == SCREEN_RESUME || screen == SCREEN_THANKS
                || screen == SCREEN_HELP) {
            return false;
        }
        if (screen == SCREEN_PROMPT) {
            go(SCREEN_INTRO);
        } else if (screen == SCREEN_TEST || screen == SCREEN_NOT_HEARD || screen == SCREEN_QUESTION) {
            sound.cancel();
            go(SCREEN_PROMPT);
        } else if (screen == SCREEN_PHOTO1) {
            go(SCREEN_HELP);
        } else if (screen == SCREEN_GRID) {
            gridMic.stop();
            go(SCREEN_PHOTO1);
        } else if (screen == SCREEN_LTE_PREP || screen == SCREEN_LTE_CHECK || screen == SCREEN_LTE_PLAN) {
            lte.cancel();
            showGrid();
        } else if (screen == SCREEN_PHOTOS) {
            // Back from the result lands on the grid: going through the LTE steps would run the test again
            if (page > 0) {
                page--;
                changed();
            } else {
                showGrid();
            }
        }
        return true;
    }

    //! The test is over: recorded and played, or the watch reported an error
    function onSoundDone() as Void {
        var next = Verdict.afterPlayback(sound.formatOk, sound.recordOk, sound.playOk);
        if (next == OUTCOME_ASK) {
            go(SCREEN_QUESTION);
            askFor(ASK_HEARD);
        } else {
            verdict(next);
        }
    }

    //! "Did you hear yourself?"
    function onHeard(yes as Boolean) as Void {
        answers.add(yes);
        var next = Verdict.decide(sound.formatOk, sound.recordOk, sound.playOk, answers);
        if (next == OUTCOME_RETRY) {
            go(SCREEN_NOT_HEARD);
        } else {
            verdict(next);
        }
    }

    function onLteReady() as Void {
        go(SCREEN_LTE_PLAN);
        askFor(ASK_PLAN);
    }

    //! The plan's answer; BACK from the menu (null) - back to the grid, as BACK on the LTE steps
    function onPlan(answer as String?) as Void {
        if (answer == null) {
            back();
            return;
        }
        go(SCREEN_LTE_CHECK);
        lte.run(answer as String);
    }

    function onLteDone() as Void {
        photos();
    }

    //! The app closes: the microphone, the sound and LTE off
    function stopAll() as Void {
        sound.cancel();
        gridMic.stop();
        lte.cancel();
    }

    function changed() as Void {
        WatchUi.requestUpdate();
    }

    private function verdict(next as Outcome) as Void {
        if (!Verdict.isFinal(next)) {
            return;   // never a verdict screen for "ask" or "retry"
        }
        outcome = next;
        at = Time.now().value();
        go(SCREEN_VERDICT);
    }

    private function showGrid() as Void {
        go(SCREEN_GRID);
        // The microphone on: the watch shows its sign; the audio dropped as it comes
        gridMic.start(method(:dropAudio), method(:gridMicDone));
    }

    function dropAudio(data as ByteArray) as Void {
    }

    function gridMicDone(ok as Boolean) as Void {
    }

    private function photos() as Void {
        Store.save(outcome, STEP_PHOTOS, lte.result, at);
        page = 0;
        go(SCREEN_PHOTOS);
    }

    private function go(next as Screen) as Void {
        screen = next;
        changed();
    }

    private function askFor(kind as Ask) as Void {
        if (ask != null) {
            (ask as Method(kind as Ask) as Void).invoke(kind);
        }
    }
}

// SPDX-License-Identifier: Apache-2.0
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

//! Draws the flow's screen (Screens) and puts up the watch's own questions. A tick of 100 ms (WristTalk's) for the
//! dots and START's blink - only while something moves.
class CheckerView extends WatchUi.View {

    const TICK_MS = 100;
    const BLINK_TICKS = 8;   // WristTalk's PULSE_MS 800

    private var _flow as Flow;
    private var _screens as Screens;
    private var _timer as Timer.Timer = new Timer.Timer();
    private var _tick as Number = 0;
    private var _ticking as Boolean = false;
    private var _begun as Boolean = false;
    private var _pending as Ask? = null;

    //! The preview: the screen as it was set, nothing moving (START's hint on, the dots at their first phase)
    var still as Boolean = false;

    function initialize(flow as Flow, begin as Boolean) {
        View.initialize();
        _begun = !begin;
        _flow = flow;
        _screens = new Screens();
        flow.ask = method(:onAsk);
    }

    function onShow() as Void {
        if (!_begun) {
            _begun = true;
            _flow.begin();
        }
        if (_pending != null) {
            var kind = _pending as Ask;
            _pending = null;
            push(kind);
        }
        tick(true);
    }

    function onHide() as Void {
        tick(false);
    }

    //! The flow asks: put up the question once this view is on top (a question asked from onShow waits for it)
    function onAsk(kind as Ask) as Void {
        _pending = kind;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        if (_pending != null) {
            var kind = _pending as Ask;
            _pending = null;
            push(kind);
        }
        var s = _screens;
        var f = _flow;
        var screen = f.screen;
        var blinkOn = (_tick / BLINK_TICKS) % 2 == 0;
        s.clear(dc);
        if (screen == SCREEN_GRID) {
            s.grid(dc);
        } else if (screen == SCREEN_INTRO) {
            s.notice(dc, texts([Rez.Strings.IntroMain, Rez.Strings.IntroHint, Rez.Strings.IntroStart]), MARK_NONE,
                blinkOn, false, _tick);
        } else if (screen == SCREEN_PROMPT) {
            s.test(dc, s.text(Rez.Strings.PressAndSay), s.text(Rez.Strings.Phrase), true, false, blinkOn, _tick);
        } else if (screen == SCREEN_TEST || screen == SCREEN_QUESTION) {
            var sound = f.sound;
            if (sound.recording || sound.finishing) {
                // START ends it: the hint steady; the dots while the microphone is on
                s.test(dc, s.text(Rez.Strings.PressWhenDone), s.text(Rez.Strings.Phrase), true, true, sound.recording,
                    _tick);
            } else {
                // Playing back (and under the question): the reply's colours, START does nothing
                s.test(dc, s.text(Rez.Strings.PlayingBack), s.text(Rez.Strings.Phrase), false, false, false, _tick);
            }
        } else if (screen == SCREEN_NOT_HEARD) {
            s.notice(dc, texts([Rez.Strings.NotHeardMain, Rez.Strings.NotHeardHint, Rez.Strings.TryAgain]), MARK_NONE,
                blinkOn, false, _tick);
        } else if (screen == SCREEN_VERDICT) {
            drawVerdict(dc, blinkOn);
        } else if (screen == SCREEN_HELP) {
            s.notice(dc, texts([Rez.Strings.HelpMain, Rez.Strings.HelpHint, Rez.Strings.Continue]), MARK_NONE,
                blinkOn, false, _tick);
        } else if (screen == SCREEN_PHOTO1) {
            s.notice(dc, texts([Rez.Strings.Photo1Main, Rez.Strings.Photo1Hint, Rez.Strings.ShowGrid]), MARK_NONE,
                blinkOn, false, _tick);
        } else if (screen == SCREEN_LTE_PREP || screen == SCREEN_LTE_PLAN) {
            drawPreparation(dc);
        } else if (screen == SCREEN_LTE_CHECK) {
            s.notice(dc, [s.text(Rez.Strings.LteChecking), s.text(Rez.Strings.UpTo) + " " + f.lte.secondsLeft() + " s"],
                MARK_NONE, false, true, _tick);
        } else if (screen == SCREEN_PHOTOS) {
            var groups = Summary.groups(f.outcome, f.lte.result);
            var stamp = Summary.stamp(new Time.Moment(f.at));
            var pages = s.photoPages(groups, stamp);
            f.pages = pages.size();
            var page = f.page < pages.size() ? f.page : pages.size() - 1;
            s.photo(dc, 2 + page, groups, pages[page], stamp);
        } else if (screen == SCREEN_THANKS) {
            s.notice(dc, texts([Rez.Strings.ThanksMain, Rez.Strings.ThanksHint, Rez.Strings.ThanksAddress]), MARK_TICK,
                false, false, _tick);
        }
    }

    //! The verdict: WristTalk's notice with its mark; "can't run" ends the test - no action, no hint
    private function drawVerdict(dc as Graphics.Dc, blinkOn as Boolean) as Void {
        var outcome = _flow.outcome;
        if (outcome == OUTCOME_READY) {
            _screens.notice(dc, texts([Rez.Strings.ReadyMain, Rez.Strings.ReadyHint, Rez.Strings.HelpUsStart]),
                MARK_TICK, blinkOn, false, _tick);
        } else if (outcome == OUTCOME_UNCONFIRMED) {
            _screens.notice(dc, texts([Rez.Strings.UnconfirmedMain, Rez.Strings.UnconfirmedHint,
                Rez.Strings.HelpUsStart]), MARK_QUESTION, blinkOn, false, _tick);
        } else if (outcome == OUTCOME_CANT_RECORD || outcome == OUTCOME_CANT_PLAY) {
            _screens.notice(dc, texts([Rez.Strings.NotReadyMain, outcome == OUTCOME_CANT_PLAY
                ? Rez.Strings.NotReadyHintPlay : Rez.Strings.NotReadyHintRecord]), MARK_BAR, false, false, _tick);
        }
    }

    //! What must go before the LTE test: the phone, and the watch's Wi-Fi where it is connected; it goes on by itself
    private function drawPreparation(dc as Graphics.Dc) as Void {
        var lte = _flow.lte;
        var ids;
        if (lte.phoneConnected && lte.wifiConnected) {
            ids = [Rez.Strings.LteBothMain, Rez.Strings.LteBothHint];
        } else if (lte.wifiConnected) {
            ids = [Rez.Strings.LteWifiLeft, Rez.Strings.LteWifiHint];
        } else if (lte.phoneConnected && lte.sawWifi) {
            ids = [Rez.Strings.LtePhoneLeft, Rez.Strings.LteLeftHint];
        } else {
            ids = [Rez.Strings.LteNoPhoneMain, Rez.Strings.LteNoPhoneHint];
        }
        _screens.notice(dc, texts(ids), MARK_NONE, false, true, _tick);
    }

    private function push(kind as Ask) as Void {
        if (kind == ASK_PLAN) {
            // "No" first: the likeliest answer, and the menu's title stays in sight with the first item chosen
            var menu = new WatchUi.Menu2({ :title => _screens.text(Rez.Strings.LtePlan) });
            menu.addItem(new WatchUi.MenuItem(_screens.text(Rez.Strings.No), null, :no, null));
            menu.addItem(new WatchUi.MenuItem(_screens.text(Rez.Strings.Yes), null, :yes, null));
            menu.addItem(new WatchUi.MenuItem(_screens.text(Rez.Strings.DontKnow), null, :unknown, null));
            WatchUi.pushView(menu, new PlanDelegate(_flow), WatchUi.SLIDE_IMMEDIATE);
        } else {
            var heard = kind == ASK_HEARD;
            WatchUi.pushView(new WatchUi.Confirmation(_screens.text(heard ? Rez.Strings.HeardYourself : Rez.Strings.Resume)),
                new AnswerDelegate(heard ? _flow.method(:onHeard) : _flow.method(:onResume)), WatchUi.SLIDE_IMMEDIATE);
        }
    }

    //! The tick runs only while something moves: START blinking, the dots, the countdown
    private function tick(on as Boolean) as Void {
        if (on && !_ticking && !still) {
            _ticking = true;
            _timer.start(method(:onTick), TICK_MS, true);
        } else if (!on && _ticking) {
            _ticking = false;
            _timer.stop();
        }
    }

    function onTick() as Void {
        _tick++;
        var screen = _flow.screen;
        // The grid and the photos stand still (a photo is being taken); everything else may move
        if (screen != SCREEN_GRID && screen != SCREEN_PHOTOS && screen != SCREEN_THANKS && screen != SCREEN_VERDICT
                || screen == SCREEN_VERDICT && Verdict.helpsUs(_flow.outcome)) {
            WatchUi.requestUpdate();
        }
    }

    private function texts(ids as Array<ResourceId>) as Array<String> {
        var out = [] as Array<String>;
        for (var i = 0; i < ids.size(); i++) {
            out.add(_screens.text(ids[i]));
        }
        return out;
    }
}

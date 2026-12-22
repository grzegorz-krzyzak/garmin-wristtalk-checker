// SPDX-License-Identifier: Apache-2.0
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

//! The Checker's screens: START goes on, BACK goes back - swiping right too (the
//! fēnix 8 sends it as the BACK key); a touch never goes forward: a select is START only right after START's own
//! press (WristTalk's Input). The watch's own questions keep their touch.
class CheckerDelegate extends WatchUi.BehaviorDelegate {

    private var _flow as Flow;
    private var _startAt as Number = -10000;

    function initialize(flow as Flow) {
        BehaviorDelegate.initialize();
        _flow = flow;
    }

    function onKeyPressed(keyEvent as WatchUi.KeyEvent) as Boolean {
        if (Input.isStart(keyEvent.getKey())) {
            _startAt = System.getTimer();
        }
        return false;
    }

    function onSelect() as Boolean {
        if (Input.fromPress(_startAt, System.getTimer())) {
            _startAt = -10000;   // one press, one START
            _flow.start();
        }
        return true;
    }

    function onBack() as Boolean {
        return _flow.back();
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        return true;
    }

    function onSwipe(swipeEvent as WatchUi.SwipeEvent) as Boolean {
        return true;
    }

    function onNextPage() as Boolean {
        return true;
    }

    function onPreviousPage() as Boolean {
        return true;
    }

    function onMenu() as Boolean {
        return true;
    }
}

//! "Did you hear yourself?" and "Continue where you left off?": the watch's own yes / no
class AnswerDelegate extends WatchUi.ConfirmationDelegate {

    private var _answer as Method(yes as Boolean) as Void;

    function initialize(answer as Method(yes as Boolean) as Void) {
        ConfirmationDelegate.initialize();
        _answer = answer;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        _answer.invoke(response == WatchUi.CONFIRM_YES);
        return true;
    }
}

//! "inReach plan?": the watch's own menu; BACK from it - no answer
class PlanDelegate extends WatchUi.Menu2InputDelegate {

    private var _flow as Flow;
    function initialize(flow as Flow) {
        Menu2InputDelegate.initialize();
        _flow = flow;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        _flow.onPlan(item.getLabel());
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        _flow.onPlan(null);
    }
}

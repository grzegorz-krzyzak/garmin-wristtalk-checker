// SPDX-License-Identifier: Apache-2.0
import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class CheckerApp extends Application.AppBase {

    private var _flow as Flow?;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var flow = new Flow();
        _flow = flow;
        return [new CheckerView(flow, true), new CheckerDelegate(flow)];
    }

    //! Leaving the app: the microphone, the sound and LTE off - nothing of the test stays
    function onStop(state as Dictionary?) as Void {
        if (_flow != null) {
            (_flow as Flow).stopAll();
        }
    }
}

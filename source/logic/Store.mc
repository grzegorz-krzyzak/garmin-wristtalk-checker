// SPDX-License-Identifier: Apache-2.0
import Toybox.Application;
import Toybox.Lang;

enum HelpStep {
    STEP_NONE,      // no "Help us" begun (never saved: the result is kept only while "Help us" is under way)
    STEP_HELP,      // "Help us" begun: its first screen, what photo 1 is, the grid
    STEP_LTE,       // the grid shown, the LTE test still to do (the tester may have left to turn Wi-Fi off)
    STEP_PHOTOS     // LTE done: the photos after the grid
}

//! What the app keeps between its runs, and only while "Help us" is under way (from its first screen to "Thank
//! you!"): the result (the verdict, LTE's findings, the plan, the date) and where "Help us" stopped - never any
//! sound. Cleared at "Thank you!", by "No" to "Continue where you left off?" and when a new test starts; leaving
//! the app in the middle of "Help us" (BACK on its first screen closes the app) keeps it (the recording lives in memory only). The
//! result is what the photos show, so the resumed app shows the same thing.
module Store {

    const KEY = "result";

    function save(outcome as Outcome, step as HelpStep, lte as LteResult, at as Number) as Void {
        Application.Storage.setValue(KEY, {
            "outcome" => outcome,
            "step" => step,
            "at" => at,
            "hasLte" => lte.hasLte,
            "exception" => lte.exception,
            "lteAvailable" => lte.lteAvailable,
            "errorCode" => lte.errorCode,
            "enableOk" => lte.enableOk,
            "http" => lte.http,
            "ms" => lte.ms,
            "wifi" => lte.wifi,
            "phone" => lte.phone,
            "plan" => lte.plan,
            "done" => lte.done
        } as Dictionary<Application.Storage.KeyType, Application.Storage.ValueType>);
    }

    //! The kept result, or null
    function load() as Dictionary? {
        var value = Application.Storage.getValue(KEY);
        return value instanceof Dictionary ? value as Dictionary : null;
    }

    function clear() as Void {
        Application.Storage.deleteValue(KEY);
    }

    //! LTE's findings back from what was kept
    function lteOf(kept as Dictionary) as LteResult {
        var lte = new LteResult();
        lte.hasLte = (kept["hasLte"] == true) as Boolean;
        lte.exception = kept["exception"] as String?;
        lte.lteAvailable = kept["lteAvailable"] as Boolean?;
        lte.errorCode = kept["errorCode"] as Number?;
        lte.enableOk = kept["enableOk"] as Boolean?;
        lte.http = kept["http"] as Number?;
        lte.ms = kept["ms"] != null ? kept["ms"] as Number : 0;
        lte.wifi = kept["wifi"] != null ? kept["wifi"] as String : lte.WIFI_UNKNOWN;
        lte.phone = (kept["phone"] == true) as Boolean;
        lte.plan = kept["plan"] as String?;
        lte.done = (kept["done"] == true) as Boolean;
        return lte;
    }
}

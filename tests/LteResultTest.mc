// SPDX-License-Identifier: Apache-2.0
import Toybox.Lang;
import Toybox.Test;

// LTE's result: "works" only when nothing else could have carried the request

function lteAnswered(code as Number) as LteResult {
    var r = new LteResult();
    r.hasLte = true;
    r.enableOk = true;
    r.http = code;
    r.ms = 1840;
    r.saw(false, r.WIFI_NOT_CONNECTED);
    return r;
}

(:test)
function noLteInTheApiIsNone(logger as Test.Logger) as Boolean {
    var r = new LteResult();
    Test.assertEqual(r.headline(), "LTE: none");
    Test.assertEqual(r.details().size(), 0);
    Test.assert(r.planLine() == null);
    return true;
}

(:test)
function anAnswerWithThePhoneAndWifiGoneWorks(logger as Test.Logger) as Boolean {
    var r = lteAnswered(200);
    r.plan = "Yes";
    Test.assert(r.works());
    Test.assertEqual(r.headline(), "LTE: works");
    // The proof on the same photo: the request and the watch's Wi-Fi
    Test.assertEqual(r.details().toString(), ["Web: 200 in 1.8 s", "Wi-Fi: not connected"].toString());
    Test.assertEqual(r.planLine(), "inReach plan (said): Yes");
    return true;
}

(:test)
function wifiConnectedAtAnyCheckIsNotProven(logger as Test.Logger) as Boolean {
    var r = lteAnswered(200);
    r.saw(false, r.WIFI_CONNECTED);      // during the request
    r.saw(false, r.WIFI_NOT_CONNECTED);  // just after: connected stays
    Test.assert(!r.works());
    Test.assertEqual(r.headline(), "LTE: not proven (Wi-Fi connected)");
    return true;
}

(:test)
function thePhoneConnectedAtAnyCheckIsNotProven(logger as Test.Logger) as Boolean {
    var r = lteAnswered(200);
    r.saw(true, r.WIFI_NOT_CONNECTED);
    r.saw(false, r.WIFI_NOT_CONNECTED);
    Test.assert(!r.works());
    Test.assertEqual(r.headline(), "LTE: not proven (phone connected)");
    return true;
}

(:test)
function wifiUnknownIsNotTakenAsConnected(logger as Test.Logger) as Boolean {
    var r = new LteResult();
    r.hasLte = true;
    r.http = 200;
    r.saw(false, r.WIFI_UNKNOWN);
    Test.assert(r.works());
    Test.assertEqual(r.details()[1], "Wi-Fi: unknown");
    return true;
}

(:test)
function anLteErrorCodeIsShown(logger as Test.Logger) as Boolean {
    var r = lteAnswered(200);
    r.http = null;
    r.errorCode = 2;
    Test.assertEqual(r.headline(), "LTE: not available, code 2");
    Test.assertEqual(r.details().toString(), ["Enable: OK", "Web: no answer", "Wi-Fi: not connected"].toString());
    return true;
}

(:test)
function anExceptionShowsItsClassOnly(logger as Test.Logger) as Boolean {
    var r = new LteResult();
    r.hasLte = true;
    r.enableOk = false;
    r.exception = "OperationNotAllowedException";
    Test.assertEqual(r.headline(), "LTE: not available (OperationNotAllowedException)");
    Test.assertEqual(r.details()[0], "Enable: OperationNotAllowedException");
    return true;
}

(:test)
function aWebErrorAndNoAnswer(logger as Test.Logger) as Boolean {
    Test.assertEqual(lteAnswered(404).headline(), "LTE: web error 404");
    var r = lteAnswered(200);
    r.http = null;
    Test.assertEqual(r.headline(), "LTE: no answer");
    var off = new LteResult();
    off.hasLte = true;
    off.lteAvailable = false;
    Test.assertEqual(off.headline(), "LTE: not available");
    return true;
}

(:test)
function secondsHaveOneDecimal(logger as Test.Logger) as Boolean {
    Test.assertEqual(LteResult.seconds(1840), "1.8");
    Test.assertEqual(LteResult.seconds(45000), "45.0");
    Test.assertEqual(LteResult.seconds(90), "0.0");
    return true;
}

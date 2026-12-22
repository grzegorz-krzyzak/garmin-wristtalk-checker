// SPDX-License-Identifier: Apache-2.0
import Toybox.Lang;

//! What the LTE test found, and its lines for the photo. Pure: the LTE test fills it, the tests make every
//! combination. "works" only when nothing else could have carried the request: the phone and the watch's Wi-Fi
//! not connected before it, during it and just after it.
class LteResult {

    const WIFI_CONNECTED = "connected";
    const WIFI_NOT_CONNECTED = "not connected";
    const WIFI_UNKNOWN = "unknown";

    var hasLte as Boolean = false;           // `Communications has :checkLteConnection`
    var exception as String? = null;         // the class of an exception from the LTE calls (never its text)
    var lteAvailable as Boolean? = null;     // checkLteConnection's :lteAvailable
    var errorCode as Number? = null;         // checkLteConnection's or the connection's :errorCode
    var enableOk as Boolean? = null;         // enableConnection(LTE) took it
    var http as Number? = null;              // the request's response code; null - no answer in time
    var ms as Number = 0;                    // the request's time
    var wifi as String = WIFI_UNKNOWN;       // the watch's Wi-Fi: "connected" if it was at any check
    var phone as Boolean = false;            // the phone connected at any check (before, during, just after)
    var plan as String? = null;              // the tester's own answer: "No" / "Yes" / "Don't know"
    var done as Boolean = false;

    function initialize() {
    }

    //! The watch's Wi-Fi or phone seen at a check: once connected, it stays so for the result
    function saw(phoneConnected as Boolean, wifiState as String) as Void {
        phone = phone || phoneConnected;
        if (wifiState.equals(WIFI_CONNECTED) || wifi.equals(WIFI_UNKNOWN)) {
            wifi = wifiState;
        }
    }

    function works() as Boolean {
        return hasLte && http != null && (http as Number) == 200 && !phone && !wifi.equals(WIFI_CONNECTED);
    }

    //! The white line: "LTE: none" / "works" / "not proven (...)" / "not available, code N" / "no answer" / ...
    function headline() as String {
        if (!hasLte) {
            return "LTE: none";
        }
        if (http != null && (http as Number) == 200) {
            if (phone) {
                return "LTE: not proven (phone connected)";
            }
            if (wifi.equals(WIFI_CONNECTED)) {
                return "LTE: not proven (Wi-Fi connected)";
            }
            return "LTE: works";
        }
        if (errorCode != null) {
            return "LTE: not available, code " + errorCode;
        }
        if (exception != null) {
            return "LTE: not available (" + exception + ")";
        }
        if (lteAvailable != null && !(lteAvailable as Boolean)) {
            return "LTE: not available";
        }
        return http == null ? "LTE: no answer" : "LTE: web error " + http;
    }

    //! The grey details (on a watch with LTE): the connection, the request, the watch's Wi-Fi
    function details() as Array<String> {
        if (!hasLte) {
            return [] as Array<String>;
        }
        var web = http == null ? "no answer" : (http as Number) + " in " + seconds(ms) + " s";
        if (http != null && (http as Number) == 200) {
            // It worked: the connection needs no line - what proves it was LTE does (Wi-Fi; the phone is in the headline)
            return ["Web: " + web, "Wi-Fi: " + wifi] as Array<String>;
        }
        var enable = enableOk == null ? "-" : (enableOk as Boolean) ? "OK" : exception != null ? exception as String : "refused";
        return ["Enable: " + enable, "Web: " + web, "Wi-Fi: " + wifi] as Array<String>;
    }

    //! The plan line - the tester's word, so marked
    function planLine() as String? {
        return hasLte && plan != null ? "inReach plan (said): " + plan : null;
    }

    //! "1.8" from 1840 ms
    static function seconds(ms as Number) as String {
        return (ms / 1000) + "." + ((ms % 1000) / 100);
    }
}

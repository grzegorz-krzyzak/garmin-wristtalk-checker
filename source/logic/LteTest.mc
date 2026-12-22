// SPDX-License-Identifier: Apache-2.0
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;

//! The LTE test of "Help us". A watch without LTE (no `checkLteConnection`): one try in the background, no step
//! for the user - "LTE: none". A watch with LTE: the phone (and the watch's Wi-Fi where it is connected) must go
//! first, the tester's word on the plan, then one request to WristTalk's website - no data from the watch - with
//! the phone and Wi-Fi checked before, during and just after it (LteResult.works).
class LteTest {

    const URL = "https://grzegorz-krzyzak.github.io/wristtalk/robots.txt";
    const LIMIT_MS = 45000;
    const POLL_MS = 250;

    var result as LteResult = new LteResult();
    var phoneConnected as Boolean = false;
    var wifiConnected as Boolean = false;
    var sawWifi as Boolean = false;          // the watch's Wi-Fi connected during this preparation: "Now turn off Bluetooth"
    var checking as Boolean = false;

    private var _poll as Timer.Timer = new Timer.Timer();
    private var _limit as Timer.Timer = new Timer.Timer();
    private var _started as Number = 0;
    private var _sentAt as Number = 0;
    private var _changed as Method() as Void;
    private var _ready as Method() as Void;
    private var _done as Method() as Void;

    function initialize(changed as Method() as Void, ready as Method() as Void, done as Method() as Void) {
        _changed = changed;
        _ready = ready;
        _done = done;
        result.hasLte = hasLte();
    }

    static function hasLte() as Boolean {
        return Communications has :checkLteConnection;
    }

    //! No LTE in the API: one try in the background (the fēnix 8 throws UnexpectedTypeException) - "LTE: none"
    function tryWithout() as Void {
        try {
            Communications.enableConnection({ :type => Communications.CONNECTION_TYPE_LTE });
            result.enableOk = true;
            Communications.disableConnection({ :type => Communications.CONNECTION_TYPE_LTE });
        } catch (e) {
            result.enableOk = false;
            result.exception = LteTest.className(e);
        }
        result.done = true;
    }

    //! The preparation: wait for the phone to go, and the watch's Wi-Fi where it is connected
    function prepare() as Void {
        sawWifi = false;
        look();
        _poll.start(method(:onPrepareTick), POLL_MS, true);
    }

    function onPrepareTick() as Void {
        look();
        _changed.invoke();
        if (!phoneConnected && !wifiConnected) {
            _poll.stop();
            _ready.invoke();
        }
    }

    //! The test, the plan answered: the phone and Wi-Fi checked all along; checkLteConnection, enableConnection,
    //! the request once connected - up to LIMIT_MS
    function run(plan as String) as Void {
        result.plan = plan;
        checking = true;
        _started = System.getTimer();
        _sentAt = 0;
        see();
        _poll.start(method(:onCheckTick), POLL_MS, true);
        _limit.start(method(:finish), LIMIT_MS, false);
        try {
            Communications.checkLteConnection(method(:onLte));
        } catch (e) {
            result.exception = LteTest.className(e);
            enable();
        }
    }

    function onCheckTick() as Void {
        see();
        _changed.invoke();
    }

    function secondsLeft() as Number {
        if (!checking) {
            return LIMIT_MS / 1000;
        }
        var left = (LIMIT_MS - (System.getTimer() - _started)) / 1000;
        return left > 0 ? left : 0;
    }

    function onLte(found as { :lteAvailable as Boolean, :errorCode as Communications.LteConnectionStatus or Null }) as Void {
        result.lteAvailable = found[:lteAvailable] == true;
        if (found[:errorCode] != null) {
            result.errorCode = found[:errorCode] as Number;
        }
        enable();
    }

    private function enable() as Void {
        try {
            Communications.enableConnection({
                :type => Communications.CONNECTION_TYPE_LTE,
                :updateCallback => method(:onConnection)
            });
            result.enableOk = true;
        } catch (e) {
            result.enableOk = false;
            result.exception = LteTest.className(e);
            finish();
        }
    }

    function onConnection(update as { :type as Communications.ConnectionType, :connected as Boolean,
            :errorCode as Communications.LteConnectionStatus or Null }) as Void {
        if (!checking) {
            return;
        }
        if (update[:connected] == true && _sentAt == 0) {
            _sentAt = System.getTimer();
            see();
            // No parameters, no headers - nothing from the watch
            Communications.makeWebRequest(URL, null, {
                :method => Communications.HTTP_REQUEST_METHOD_GET,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_TEXT_PLAIN
            }, method(:onResponse));
        } else if (update[:connected] == false && update[:errorCode] != null) {
            result.errorCode = update[:errorCode] as Number;
        }
    }

    function onResponse(code as Number, data as String or Null) as Void {
        if (!checking) {
            return;
        }
        result.http = code;
        result.ms = System.getTimer() - _sentAt;
        see();   // just after the request
        finish();
    }

    //! Done, or the limit: the connection off, the last look
    function finish() as Void {
        if (!checking) {
            return;
        }
        checking = false;
        _poll.stop();
        _limit.stop();
        see();
        try {
            Communications.disableConnection({ :type => Communications.CONNECTION_TYPE_LTE });
        } catch (e) {
            // already off
        }
        result.done = true;
        _done.invoke();
    }

    //! BACK during the preparation or the test: nothing kept from it
    function cancel() as Void {
        _poll.stop();
        _limit.stop();
        if (checking) {
            checking = false;
            try {
                Communications.disableConnection({ :type => Communications.CONNECTION_TYPE_LTE });
            } catch (e) {
                // already off
            }
        }
        var plan = result.plan;
        result = new LteResult();
        result.hasLte = hasLte();
        result.plan = plan;
    }

    //! The phone and the watch's Wi-Fi now
    private function look() as Void {
        var s = System.getDeviceSettings();
        phoneConnected = s.phoneConnected;
        wifiConnected = LteTest.wifiState().equals(result.WIFI_CONNECTED);
        sawWifi = sawWifi || wifiConnected;
    }

    private function see() as Void {
        look();
        result.saw(phoneConnected, LteTest.wifiState());
    }

    //! "connected" / "not connected" / "unknown" - the API tells whether the watch is connected to a Wi-Fi network,
    //! not whether its Wi-Fi is on (measured on the fēnix 8: "not connected" with Wi-Fi on and off)
    static function wifiState() as String {
        var info = System.getDeviceSettings().connectionInfo;
        if (!info.hasKey(:wifi)) {
            return "unknown";
        }
        return (info[:wifi] as System.ConnectionInfo).state == System.CONNECTION_STATE_CONNECTED
            ? "connected" : "not connected";
    }

    //! An exception's class - never its text
    static function className(e as Exception) as String {
        if (e instanceof Lang.UnexpectedTypeException) {
            return "UnexpectedTypeException";
        }
        if (e instanceof Lang.InvalidValueException) {
            return "InvalidValueException";
        }
        if (e instanceof Lang.OperationNotAllowedException) {
            return "OperationNotAllowedException";
        }
        if (e instanceof Lang.ValueOutOfBoundsException) {
            return "ValueOutOfBoundsException";
        }
        return "Exception";
    }
}

// SPDX-License-Identifier: Apache-2.0
import Toybox.Audio;
import Toybox.Lang;
import Toybox.Timer;

//! The sound test: the watch records the phrase in WristTalk's format and plays it back as WristTalk plays a
//! reply. The recording lives in memory only - played once, then dropped; never kept or sent.
class SoundTest {

    const REST_WAIT_MS = 1500;    // after START: the microphone's last audio, as WristTalk's REST_WAIT_MS
    const RECORD_CAP_MS = 8000;   // the phrase takes about 2 s; the recording ends by itself after this
    const VOLUME = 95;            // WristTalk's "Loud" - the app's own volume, the watch's own untouched

    var formatOk as Boolean = true;
    var recordOk as Boolean = true;
    var playOk as Boolean = true;
    var recording as Boolean = false;
    var finishing as Boolean = false;    // START pressed: the last audio still coming
    var playing as Boolean = false;

    var recorder as Recorder = new Recorder();
    var player as Player = new Player();

    private var _audio as ByteArray? = null;
    private var _timer as Timer.Timer = new Timer.Timer();
    private var _done as Method() as Void;

    //! `done`: the test is over - recorded and played, or stopped by an error the watch reported
    function initialize(done as Method() as Void) {
        _done = done;
    }

    //! WristTalk's recording format on this watch (Audio.Capture.isFormatSupported)
    function checkFormat() as Boolean {
        try {
            formatOk = Audio.Capture.isFormatSupported(VoiceSource.FORMAT);
        } catch (e) {
            formatOk = false;
        }
        return formatOk;
    }

    function startRecording() as Void {
        recordOk = true;
        playOk = true;
        _audio = []b;
        if (!recorder.start(method(:onData), method(:onRecorded))) {
            recordOk = false;
            end();
            return;
        }
        recording = true;
        _timer.start(method(:finish), RECORD_CAP_MS, false);
    }

    //! START, or the cap: the microphone stops at once, then up to REST_WAIT_MS for what its buffer still holds
    function finish() as Void {
        if (!recording) {
            return;
        }
        recording = false;
        finishing = true;
        _timer.stop();
        _timer.start(method(:onRest), REST_WAIT_MS, false);
        recorder.stop();
    }

    function onData(data as ByteArray) as Void {
        if (_audio != null) {
            (_audio as ByteArray).addAll(data);
        }
    }

    //! The microphone's end: all of it handed over (ok), or its error
    function onRecorded(ok as Boolean) as Void {
        if (!ok) {
            recordOk = false;
        }
        if (finishing) {
            onRest();
        } else if (recording && !ok) {
            recording = false;
            _timer.stop();
            end();
        }
    }

    //! The rest came (or did not in time): play it - or the recording failed
    function onRest() as Void {
        if (!finishing) {
            return;
        }
        finishing = false;
        _timer.stop();
        if (_audio == null || (_audio as ByteArray).size() == 0) {
            recordOk = false;
        }
        if (!recordOk) {
            end();
            return;
        }
        playing = true;
        if (!player.start(_audio as ByteArray, VOLUME, true, method(:onPlayed))) {
            playing = false;
            playOk = false;
            end();
        }
    }

    function onPlayed(ok as Boolean) as Void {
        playing = false;
        playOk = ok;
        end();
    }

    //! BACK in the middle: nothing reported, the sound dropped
    function cancel() as Void {
        _timer.stop();
        if (recording || finishing) {
            recorder.stop();
        }
        if (playing) {
            player.stop();
        }
        recording = false;
        finishing = false;
        playing = false;
        _audio = null;
    }

    private function end() as Void {
        _audio = null;   // the recording is dropped once played (or failed) - nothing of it stays
        _done.invoke();
    }
}

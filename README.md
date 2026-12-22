# WristTalk Checker

A small Connect IQ watch app: can your Garmin watch run
[WristTalk](https://github.com/grzegorz-krzyzak/garmin-wristtalk#readme), the voice assistant for Home Assistant?
Check it before you set anything up.

**Get it:** [Connect IQ store](https://apps.garmin.com/apps/6a4e1490-8c7e-463a-93f1-5cbbcb0770bc) - free.

## What it does

The check takes a minute: press START, say "Testing, one, two, three", and the watch plays it back. If you heard
yourself, your watch has what WristTalk needs: its microphone records in WristTalk's format and its speaker plays
the reply. WristTalk also needs Home Assistant with the WristTalk integration and Garmin Connect on your phone.

**Help us (optional).** WristTalk is tested on a few watches. The app then shows a few screens to photograph: a grid
that shows where your watch puts its microphone sign, and your watch's details with the result. Send the photos to
wristtalk.app@gmail.com - they help bring WristTalk to your watch. On a watch with LTE, this part also checks whether
an app can reach the internet over the watch's LTE: it asks you to turn off Bluetooth on your phone for a moment and
makes one request to WristTalk's website.

## Privacy

Your voice is never saved or sent: the recording stays in the watch's memory, is played back once and dropped. The
app sends nothing about you or your watch. Details: the
[privacy policy](https://grzegorz-krzyzak.github.io/wristtalk/privacy/#wristtalk-checker).

## Build

With the [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) and a developer key
(`~/.connectiq/developer_key.der`, or `CIQ_KEY`):

```
tools/build.sh dev [device]    # simulator build, bin/checker.prg
tools/build.sh run [device]    # build and start it in the simulator
tools/build.sh test [device]   # unit tests in the simulator
tools/build.sh strict          # every watch of products.txt, strict type check
```

`products.txt` and the per-watch resources come from the SDK's device profiles: `python3 tools/resources.py`; the
launcher icons at each watch's size: `python3 tools/icons.py` (needs Pillow).

## License

Apache License 2.0 - see `LICENSE` and `NOTICE`. The names "WristTalk" and "WristTalk Checker" and the icon are not
covered by the licence: a modified or republished copy must use its own name and icon.

A personal, non-commercial hobby project by a private individual. Not affiliated with or endorsed by Garmin, the Open
Home Foundation or Home Assistant.

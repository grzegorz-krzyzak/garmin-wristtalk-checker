// SPDX-License-Identifier: Apache-2.0
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

//! What the photos after the grid show: the watch, the sound, LTE, the plan - groups of [text, white?] rows,
//! and the stamp (the date and the version) every photo repeats. The rows only; Pages splits them.
module Summary {

    //! [[text, white], ...] per group: the watch; the sound; LTE's line with its details and the plan - "works", what
    //! proves it (the watch's Wi-Fi) and the plan on one photo (with the sound where LTE has no details: "none").
    //! A group never splits across photos.
    function groups(sound as Outcome, lte as LteResult) as Array<Array<Array> > {
        var s = System.getDeviceSettings();
        var f = s.firmwareVersion as Array<Number>;
        var part = (s has :partNumber) && s.partNumber != null ? s.partNumber as String : "-";
        var groups = [
            [
                [text(Rez.Strings.Watch), true],
                [text(Rez.Strings.Part) + " " + part, false],
                [text(Rez.Strings.Software) + " " + f[0] + "." + f[1].format("%02d"), false]
            ],
            [[text(sound == OUTCOME_READY ? Rez.Strings.SoundOk : Rez.Strings.SoundUnconfirmed), true]]
        ] as Array<Array<Array> >;
        var details = lte.details();
        if (details.size() == 0) {
            // No details ("LTE: none"): the line stays with the sound - one photo less
            groups[1].add([lte.headline(), true]);
        } else {
            var group = [[lte.headline(), true]] as Array<Array>;
            for (var i = 0; i < details.size(); i++) {
                group.add([details[i], false]);
            }
            // The plan with it: "works" and what proves it (Wi-Fi) and the tester's plan on one photo
            var plan = lte.planLine();
            if (plan != null) {
                group.add([plan, true]);
            }
            groups.add(group);
        }
        return groups;
    }

    //! The date and the version, grey, on every photo - they tie one tester's photos together
    function stamp(at as Time.Moment) as Array<Array> {
        var t = Gregorian.info(at, Time.FORMAT_SHORT);
        var date = t.year + "-" + (t.month as Number).format("%02d") + "-" + t.day.format("%02d") + " "
            + t.hour.format("%02d") + ":" + t.min.format("%02d");
        return [[date, false], ["v" + APP_VERSION, false]] as Array<Array>;
    }

    function text(id as ResourceId) as String {
        return WatchUi.loadResource(id) as String;
    }
}

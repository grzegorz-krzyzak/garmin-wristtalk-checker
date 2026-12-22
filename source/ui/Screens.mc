// SPDX-License-Identifier: Apache-2.0
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

enum Mark {
    MARK_NONE,
    MARK_TICK,       // done
    MARK_BAR,        // no entry
    MARK_QUESTION
}

//! The Checker's drawing, one place for the app and the preview (the preview's sheets are the app's pictures):
//! WristTalk's notice (a mark in a ring, the message white, the hint grey, the action white), WristTalk's bubbles,
//! Mic Indicator Grid's grid and the photos of the result. Everything centred on the screen - the Checker has no
//! status line. A model is its layout (WristTalk's Layout, layout.mss) and its texts; nothing here names one.
class Screens {

    var layout as Layout;
    private var _startHint as WatchUi.BitmapResource;

    function initialize() {
        layout = Layout.ofThisWatch();
        _startHint = WatchUi.loadResource(Rez.Drawables.StartHint) as WatchUi.BitmapResource;
    }

    function clear(dc as Graphics.Dc) as Void {
        Capabilities.smoothEdges(dc);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
    }

    //! WristTalk's notice layout, the block in the middle of the screen. `parts`: the message, the hint and - when
    //! START does something - the action (white, with START's hint); `waiting`: WristTalk's grey dots under it, in
    //! the block. The lines follow the round screen: each as wide as the screen is at its height.
    function notice(dc as Graphics.Dc, parts as Array<String>, mark as Mark, hint as Boolean, waiting as Boolean,
            phase as Number) as Void {
        var l = layout;
        var font = Graphics.FONT_XTINY;
        var colors = [Graphics.COLOR_WHITE, Graphics.COLOR_LT_GRAY, Graphics.COLOR_WHITE];
        var gap = l.lineHeight / 2 + l.bubbleGap / 2;   // a clear break: the lines' own spacing is already wide
        var markH = mark != MARK_NONE ? 2 * l.markRadius + l.markGap : 0;
        var dotsH = waiting ? gap + l.dotsHeight : 0;
        // Twice: the lines depend on where the block starts, the start on how many lines there are
        var top = 0;
        var lines = [] as Array<Array<String> >;
        for (var pass = 0; pass < 2; pass++) {
            lines = [] as Array<Array<String> >;
            var y = top + markH;
            var total = markH;
            for (var i = 0; i < parts.size(); i++) {
                // The message may be a little wider than the hint (it stands higher, where the round screen is
                // narrower); the action is one short line
                var part = shaped(dc, parts[i], font, y, i == 2 ? fill(Rez.Styles.checker_fill_action.px)
                    : i == 0 ? fill(Rez.Styles.checker_fill_main.px) : fill(Rez.Styles.checker_fill_hint.px));
                lines.add(part);
                var h = part.size() * l.lineHeight + (i < parts.size() - 1 ? gap : 0);
                y += h;
                total += h;
            }
            top = (l.height - total - dotsH) / 2;
        }
        if (mark != MARK_NONE) {
            drawMark(dc, l.centreX, top + l.markRadius, mark);
        }
        var y = top + markH;
        for (var i = 0; i < lines.size(); i++) {
            dc.setColor(colors[i], Graphics.COLOR_TRANSPARENT);
            for (var k = 0; k < lines[i].size(); k++) {
                dc.drawText(l.centreX, y, font, lines[i][k], Graphics.TEXT_JUSTIFY_CENTER);
                y += l.lineHeight;
            }
            y += gap;
        }
        if (hint) {
            dc.drawBitmap(l.hintX, l.hintY, _startHint);
        }
        if (waiting) {
            var dots = Bubbles.dotsItem(false, Bubbles.REPLY_BUBBLE, false);
            var left = l.replyLeft;
            l.replyLeft = l.centreX - l.dotsWidth / 2;
            Bubbles.drawItem(dc, l, dots, font, y, phase);
            l.replyLeft = left;
        }
    }

    //! The test's screen: a grey line over the phrase's bubble - the command's colours while the user speaks, the
    //! reply's while the watch plays it back - and WristTalk's listening dots under it while recording. The dots'
    //! place is kept when they are not shown: nothing moves between the screens.
    function test(dc as Graphics.Dc, line as String, phrase as String, command as Boolean, dots as Boolean,
            hint as Boolean, phase as Number) as Void {
        var l = layout;
        var font = Graphics.FONT_XTINY;
        if (hint) {
            dc.drawBitmap(l.hintX, l.hintY, _startHint);
        }
        var items = [
            note(line, font),
            Bubbles.textItem(l, phrase, font, command, command ? Bubbles.COMMAND_BUBBLE : Bubbles.REPLY_BUBBLE,
                Graphics.COLOR_WHITE),
            Bubbles.dotsItem(true, Bubbles.COMMAND_BUBBLE, true)
        ] as Array<Array>;
        var y = 0;
        // The note wrapped where it stands, then the block centred again
        var noteText = joined(items[0][1] as Array<String>);
        for (var pass = 0; pass < 3; pass++) {
            if (pass > 0) {
                items[0] = [ITEM_NOTE, shaped(dc, noteText, font, y, fill(Rez.Styles.checker_fill_action.px)), true, 0,
                    Graphics.COLOR_LT_GRAY];
            }
            var total = 0;
            for (var i = 0; i < items.size(); i++) {
                total += (i > 0 ? l.bubbleGap : 0) + Bubbles.itemHeight(l, items[i]);
            }
            y = (l.height - total) / 2;
        }
        // No reply comes in the Checker, so a bubble needs no side - WristTalk's own drawing, its edge moved so
        // that each bubble stands in the middle
        var right = l.commandRight;
        var left = l.replyLeft;
        for (var i = 0; i < items.size(); i++) {
            var w = width(dc, items[i], font);
            l.commandRight = l.centreX + w / 2;
            l.replyLeft = l.centreX - w / 2;
            if (i < 2 || dots) {
                Bubbles.drawItem(dc, l, items[i], font, y, phase);
            }
            y += Bubbles.itemHeight(l, items[i]) + l.bubbleGap;
        }
        l.commandRight = right;
        l.replyLeft = left;
    }

    //! Mic Indicator Grid's grid, unchanged - nothing else on it
    function grid(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var major = w > 300 ? 2 : 1;

        if (System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND) {
            dc.setPenWidth(1);
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            for (var k = 1; k < 10; k++) {
                dc.drawCircle(w / 2, h / 2, (w / 2) * k / 10);
            }
        }
        // Lines every 5 %, every 10 % stronger; the centre lines last, on top
        for (var i = 1; i < 20; i++) {
            if (i == 10) {
                continue;
            }
            var strong = i % 2 == 0;
            dc.setPenWidth(strong ? major : 1);
            dc.setColor(strong ? Graphics.COLOR_LT_GRAY : Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            var x = (w * i + 10) / 20;
            var y = (h * i + 10) / 20;
            dc.drawLine(x, 0, x, h);
            dc.drawLine(0, y, w, y);
        }
        dc.setPenWidth(major);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(w / 2, 0, w / 2, h);
        dc.drawLine(0, h / 2, w, h / 2);

        // Labels 20, 40, 60, 80 beside the lines they name: the 10 % band at the edge stays free of text
        var font = Graphics.FONT_XTINY;
        var gap = major + 2;
        for (var p = 20; p < 100; p += 20) {
            var x = (w * p + 50) / 100;
            var y = (h * p + 50) / 100;
            dc.drawText(x + gap, h / 2 + gap, font, p.toString(), Graphics.TEXT_JUSTIFY_LEFT);
            dc.drawText(w / 2 + gap, y + gap, font, p.toString(), Graphics.TEXT_JUSTIFY_LEFT);
        }
        dc.setPenWidth(1);
    }

    //! The photos after the grid: which groups each one shows (Pages.split on this screen's heights)
    function photoPages(groups as Array<Array<Array> >, stamp as Array<Array>) as Array<Array<Number> > {
        var heights = [] as Array<Number>;
        for (var i = 0; i < groups.size(); i++) {
            heights.add(rowsHeight(groups[i]) + gap());
        }
        return Pages.split(heights, fixed(stamp), area());
    }

    //! One photo: "Photo N" and "Your watch", its groups apart, the stamp; START's hint
    function photo(dc as Graphics.Dc, number as Number, groups as Array<Array<Array> >, shown as Array<Number>,
            stamp as Array<Array>) as Void {
        var l = layout;
        var font = Graphics.FONT_XTINY;
        var gap = gap();
        dc.drawBitmap(l.hintX, l.hintY, _startHint);
        var rows = [] as Array<Array<Array> >;
        for (var i = 0; i < shown.size(); i++) {
            rows.add(groups[shown[i]]);
        }
        rows.add(stamp);
        var h = 2 * l.lineHeight + rows.size() * gap;
        for (var i = 0; i < rows.size(); i++) {
            h += rowsHeight(rows[i]);
        }
        var y = (l.height - area()) / 2 + (area() - h) / 2;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(l.centreX, y, font, text(Rez.Strings.Photo) + " " + number, Graphics.TEXT_JUSTIFY_CENTER);
        y += l.lineHeight;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(l.centreX, y, font, text(Rez.Strings.YourWatch), Graphics.TEXT_JUSTIFY_CENTER);
        y += l.lineHeight + gap;
        for (var g = 0; g < rows.size(); g++) {
            var group = rows[g];
            for (var i = 0; i < group.size(); i++) {
                var row = group[i];
                dc.setColor(row[1] == true ? Graphics.COLOR_WHITE : Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
                dc.drawText(l.centreX, y, font, row[0] as String, Graphics.TEXT_JUSTIFY_CENTER);
                y += l.lineHeight;
            }
            y += gap;
        }
    }

    //! A per cent from layout.mss as a fraction
    private function fill(percent as Number) as Float {
        return percent / 100.0;
    }

    //! The photos' area: 86 % of the height, centred - the title and the stamp are short lines that fit near the edge
    private function area() as Number {
        return Layout.px(layout.height * 0.86);
    }

    //! Between the groups: the intro's gap - readable before one photo
    private function gap() as Number {
        return layout.lineHeight / 2;
    }

    //! A photo's own: the title (two lines), its gap, the stamp (its own gap not counted, as on the sheets)
    private function fixed(stamp as Array<Array>) as Number {
        return 2 * layout.lineHeight + gap() + rowsHeight(stamp);
    }

    private function rowsHeight(rows as Array<Array>) as Number {
        return rows.size() * layout.lineHeight;
    }

    //! WristTalk's notice mark (AssistView.drawMark): a white ring with its sign drawn to the ring's size
    private function drawMark(dc as Graphics.Dc, cx as Number, cy as Number, mark as Mark) as Void {
        var r = layout.markRadius;
        var pen = layout.markPen;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(pen);
        dc.drawCircle(cx, cy, r);
        if (mark == MARK_TICK) {
            var side = Layout.px(r * 0.45);
            var cornerX = cx - Layout.px(r * 0.12);
            var cornerY = cy + Layout.px(r * 0.33);
            dc.drawLine(cx - side, cy, cornerX, cornerY);
            dc.drawLine(cornerX, cornerY, cx + side, cy - Layout.px(r * 0.3));
        } else if (mark == MARK_QUESTION) {
            dc.drawText(cx, cy, Graphics.FONT_XTINY, "?", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            var half = Layout.px(r * 0.6);
            dc.fillRectangle(cx - half, cy - pen + 1, 2 * half + 1, 2 * pen - 1);
        }
        dc.setPenWidth(1);
    }

    //! Words into lines from `top` down, each no wider than the screen at its height; no word alone on the last
    //! line ("sent.", "us."): the text wrapped a little narrower - at most one line more than the plain wrap
    private function shaped(dc as Graphics.Dc, t as String, font as Graphics.FontDefinition, top as Number,
            fill as Float) as Array<String> {
        var out = wrapped(dc, t, font, top, fill);
        var lines = out.size();
        for (var k = 1; k <= 10 && out.size() > 1 && out[out.size() - 1].find(" ") == null; k++) {
            var narrower = wrapped(dc, t, font, top, fill - 0.04 * k);
            if (narrower.size() > lines + 1) {
                break;
            }
            out = narrower;
        }
        return out;
    }

    private function wrapped(dc as Graphics.Dc, t as String, font as Graphics.FontDefinition, top as Number,
            fill as Float) as Array<String> {
        var l = layout;
        var words = [] as Array<String>;
        var rest = t;
        var space = rest.find(" ");
        while (space != null) {
            words.add(rest.substring(0, space) as String);
            rest = rest.substring(space + 1, null) as String;
            space = rest.find(" ");
        }
        words.add(rest);
        var out = [] as Array<String>;
        var line = "";
        for (var i = 0; i < words.size(); i++) {
            var y = top + out.size() * l.lineHeight;
            var room = 2 * l.chordHalf(y + l.lineHeight / 2) * fill;
            // Never narrower than 55 % of the screen: on the big AMOLED screens narrow top lines made the block
            // taller, it then stood higher, where the screen is narrower still - "Press / START / to / begin"
            var floor = l.width * fill(Rez.Styles.checker_fill_floor.px);
            room = room > floor ? room : floor;
            // The cap: WristTalk's notice width (72 %) by default, wider where a screen group needs it
            var cap = l.width * fill(Rez.Styles.checker_fill_cap.px);
            room = room < cap ? room : cap;
            var tryLine = line.length() == 0 ? words[i] : line + " " + words[i];
            if (line.length() > 0 && dc.getTextWidthInPixels(tryLine, font) > room) {
                out.add(line);
                line = words[i];
            } else {
                line = tryLine;
            }
        }
        out.add(line);
        return out;
    }

    //! A bubble's width, as `Bubbles.drawBubble` takes it (the widest line and the padding) - the dots' their own
    private function width(dc as Graphics.Dc, item as Array, font as Graphics.FontDefinition) as Number {
        if (item[0] == ITEM_DOTS) {
            return layout.dotsWidth;
        }
        var widest = 0;
        var lines = item[1] as Array<String>;
        for (var k = 0; k < lines.size(); k++) {
            var w = dc.getTextWidthInPixels(lines[k], font);
            widest = w > widest ? w : widest;
        }
        return widest + 2 * layout.bubblePad;
    }

    //! A grey line without a bubble - WristTalk's note ("No reply"), here over the phrase
    private function note(t as String, font as Graphics.FontDefinition) as Array {
        var fitted = Graphics.fitTextToArea(t, font, layout.textWide, layout.textTall, false);
        return [ITEM_NOTE, Bubbles.split(fitted != null ? fitted : t), true, 0, Graphics.COLOR_LT_GRAY];
    }

    private function joined(lines as Array<String>) as String {
        var t = "";
        for (var i = 0; i < lines.size(); i++) {
            t += (i > 0 ? " " : "") + lines[i];
        }
        return t;
    }

    function text(id as ResourceId) as String {
        return WatchUi.loadResource(id) as String;
    }
}

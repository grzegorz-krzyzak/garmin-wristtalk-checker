/* Corrections to the computed layout (source/ui/Layout.mc), in pixels: all 0 here. A screen the formulas do
   not suit gets its own sheet - resources-<device>/layout.mss or resources-<shape>-<w>x<h>/layout.mss - with
   only the classes it changes (a sheet replaces a class whole: one class per value). */
tune_status_y { px: 0; }
tune_icon_y { px: 0; }
tune_header_line_y { px: 0; }
tune_content_top { px: 0; }
tune_content_bottom { px: 0; }
tune_talk_bottom { px: 0; }
tune_mark_radius { px: 0; }
tune_reply_left { px: 0; }
tune_command_right { px: 0; }
tune_scroll_x { px: 0; }
/* The Checker's own (source/ui/Screens.mc): how much of the round screen's width at its height a notice's line may
   take, in per cent - the message, the hint, the action (and the test's note) - and the floor and the cap, in per cent of the
   screen's width. A screen group whose breaks come out uneven gets its own values in resources-<shape>-<w>x<h>. */
checker_fill_main { px: 80; }
checker_fill_hint { px: 70; }
checker_fill_action { px: 90; }
checker_fill_floor { px: 55; }
checker_fill_cap { px: 72; }

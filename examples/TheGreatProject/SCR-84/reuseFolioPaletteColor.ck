// SCR-84.02: reuse Folio Palette Color.
@import "../../../tools/multimedia/text/TextFolioPalette.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolioPalette palette;
check(palette.set("Accent",0x335577),"define a reusable color");
TextStyle style;
style.color(palette.color("Accent"));
<<< "packed accent RGB", palette.color("Accent") >>>;

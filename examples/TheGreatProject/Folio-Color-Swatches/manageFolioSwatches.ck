// SCR-56.02: manage Folio Swatches.
@import "../../../tools/multimedia/text/TextFolioPalette.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolioPalette palette;
check(palette.set("Accent",0x335577) && palette.set("Neutral",0x777777) &&
      palette.set("Accent",0x446688),"replace a swatch without adding another");
<<< "swatch count and accent", palette.size(), palette.color("Accent") >>>;

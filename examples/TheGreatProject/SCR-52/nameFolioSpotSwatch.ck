// SCR-52.01: name Folio Spot Swatch.
@import "../../../tools/multimedia/text/TextFolioPalette.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolioPalette palette;
// The packed RGB value is a preview color for the named ink.
check(palette.set("Special ink",0x783412),"register a named ink preview");
<<< "preview packed RGB", palette.color("Special ink") >>>;

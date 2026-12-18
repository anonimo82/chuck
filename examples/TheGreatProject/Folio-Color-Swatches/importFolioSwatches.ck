// SCR-56.03: import Folio Swatches.
// Arguments: input.gpl.
@import "../../../tools/multimedia/text/TextFolioPalette.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"Supply the path listed in the header");

TextFolioPalette palette;
check(palette.importPalette(me.arg(0),"Imported "),"load a GPL palette");
<<< "swatch count and first color", palette.size(), palette.color("Imported 0") >>>;

// SCR-56.01: resolve Folio Named Color.
@import "../../../tools/multimedia/text/TextFolioPalette.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolioPalette palette;
check(palette.set("Accent",0x336699),"register a custom name");
<<< "custom and standard RGB", palette.color("Accent"), palette.color("RebeccaPurple") >>>;

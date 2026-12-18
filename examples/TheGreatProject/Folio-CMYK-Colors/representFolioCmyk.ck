// SCR-51.01: represent Folio Cmyk.
@import "../../../tools/multimedia/text/TextFolioPalette.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolioPalette.cmyk(0x6080a0) => vec4 ink;
<<< "normalized C M Y K", ink >>>;

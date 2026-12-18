// SCR-18.01: set Folio Kerning.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
style.metrics("AV").x => float before;
check(style.openTypeFeatures("kern=0"),"disable pair kerning for comparison");
<<< "width before and after", before, style.metrics("AV").x >>>;

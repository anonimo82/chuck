// SCR-19.01: shape Folio Ligatures.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

// The selected font determines whether this OpenType feature has a glyph.
TextStyle style;
style.metrics("office").x => float before;
check(style.openTypeFeatures("liga=1"),"request OpenType feature");
<<< "width before and after", before, style.metrics("office").x >>>;

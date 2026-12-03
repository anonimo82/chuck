// SCR-19.03: shape Folio Small Caps.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

// The selected font determines whether this OpenType feature has a glyph.
TextStyle style;
style.metrics("Small Caps").x => float before;
check(style.openTypeFeatures("smcp=1"),"request OpenType feature");
<<< "width before and after", before, style.metrics("Small Caps").x >>>;

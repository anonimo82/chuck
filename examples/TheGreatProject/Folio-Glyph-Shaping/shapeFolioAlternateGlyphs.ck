// SCR-19.04: shape Folio Alternate Glyphs.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

// The selected font determines whether this OpenType feature has a glyph.
TextStyle style;
style.metrics("Alternate").x => float before;
check(style.openTypeFeatures("salt=1"),"request OpenType feature");
<<< "width before and after", before, style.metrics("Alternate").x >>>;

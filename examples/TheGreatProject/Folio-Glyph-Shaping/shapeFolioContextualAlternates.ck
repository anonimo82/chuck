// SCR-19.02: shape Folio Contextual Alternates.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

// The selected font determines whether this OpenType feature has a glyph.
TextStyle style;
style.metrics("Context").x => float before;
check(style.openTypeFeatures("calt=1"),"request OpenType feature");
<<< "width before and after", before, style.metrics("Context").x >>>;

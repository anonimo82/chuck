// SCR-17.02: measure Folio Font Ascent.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
<<< "font ascent", style.fontMetrics().x >>>;

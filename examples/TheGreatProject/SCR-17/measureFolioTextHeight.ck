// SCR-17.01: measure Folio Text Height.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
<<< "logical height", style.metrics("Ag").y >>>;

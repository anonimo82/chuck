// SCR-17.05: measure Folio Text Baseline.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
<<< "first baseline from top", style.metrics("Ag").z >>>;

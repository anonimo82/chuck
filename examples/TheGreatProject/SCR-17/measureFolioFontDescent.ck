// SCR-17.03: measure Folio Font Descent.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
<<< "font descent", style.fontMetrics().y >>>;

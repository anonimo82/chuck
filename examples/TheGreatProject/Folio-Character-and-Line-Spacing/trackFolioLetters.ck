// SCR-18.02: track Folio Letters.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
style.metrics("TRACK").x => float before;
style.letterSpacing(4);
<<< "width before and after", before, style.metrics("TRACK").x >>>;

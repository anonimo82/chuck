// SCR-17.04: measure Folio Text Width.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
<<< "unwrapped widths", style.metrics("A").x, style.metrics("AB").x >>>;

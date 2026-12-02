// SCR-16.03: select Folio Font Family.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
"Sans" => string family;
style.font(family);
<<< family, "measured width", style.metrics("Sample").x >>>;

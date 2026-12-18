// SCR-16.05: style Folio Font Variant.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
style.font("Sans");
style.weight(700);
style.italic(1);
<<< "weight and italic", style.weight(), style.italic() >>>;

// SCR-18.04: space Folio Words.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style;
style.metrics("M M").x => float before;
check(style.wordSpacing(12),"add space only to word separators");
<<< "width before and after", before, style.metrics("M M").x >>>;

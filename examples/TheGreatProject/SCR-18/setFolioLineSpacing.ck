// SCR-18.03: set Folio Line Spacing.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextParagraphStyle paragraph;
paragraph.lineSpacing(1.5);
<<< "line spacing factor", paragraph.lineSpacing() >>>;

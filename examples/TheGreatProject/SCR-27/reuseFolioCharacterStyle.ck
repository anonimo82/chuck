// SCR-27.01: reuse Folio Character Style.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextStyle style, derived;
TextDocument doc;
style.fontSize(22);
check(derived.inherit(style) && doc.addParagraph("Paragraph",derived),"reuse font properties in a second style");
<<< "inherited character size", derived.fontSize() >>>;

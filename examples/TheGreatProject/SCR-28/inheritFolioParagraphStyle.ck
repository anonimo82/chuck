// SCR-28.02: inherit Folio Paragraph Style.
@import "TextIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextDocument doc;
TextStyle style;
TextParagraphStyle paragraph;
check(doc.addParagraph("One short paragraph",style),"insert text");
paragraph.marginLeft(12);
TextParagraphStyle derived;
check(derived.inherit(paragraph) && doc.setParagraphLayout(0,derived),"inherit paragraph properties");
<<< "inherited left margin", derived.marginLeft() >>>;

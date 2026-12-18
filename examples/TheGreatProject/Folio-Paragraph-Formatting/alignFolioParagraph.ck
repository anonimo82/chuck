// SCR-21.01: align Folio Paragraph.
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
check(paragraph.alignment(1)==1,"center the paragraph");
check(doc.setParagraphLayout(0,paragraph),"apply layout");
int size[2];
check(doc.measureParagraph(0,200,size),"measure formatted text");
<<< "paragraph bounds", size[0], size[1] >>>;

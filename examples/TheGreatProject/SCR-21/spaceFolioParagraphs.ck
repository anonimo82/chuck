// SCR-21.05: space Folio Paragraphs.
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
check(paragraph.marginTop(6)==6 && paragraph.marginBottom(9)==9,"set before and after spacing");
check(doc.setParagraphLayout(0,paragraph),"apply layout");
int size[2];
check(doc.measureParagraph(0,200,size),"measure formatted text");
<<< "paragraph bounds", size[0], size[1] >>>;

// SCR-21.04: set Folio Tab Stops.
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
check(doc.setParagraphText(0,"A\tB") && paragraph.tabStops([96,120]),"add tab stops");
check(doc.setParagraphLayout(0,paragraph),"apply layout");
int size[2];
check(doc.measureParagraph(0,200,size),"measure formatted text");
<<< "paragraph bounds", size[0], size[1] >>>;

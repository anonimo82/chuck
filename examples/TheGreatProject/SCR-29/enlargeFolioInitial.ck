// SCR-29.04: enlarge Folio Initial.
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
int before[2], after[2];
check(doc.measureParagraph(0,200,before) && paragraph.initialScale(3) && doc.setParagraphLayout(0,paragraph) &&
      doc.measureParagraph(0,200,after),"enlarge the initial grapheme");
<<< "height before and after", before[1], after[1] >>>;

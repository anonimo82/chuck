// SCR-28.03: update Many Folio Paragraphs.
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
check(doc.addParagraph("Another paragraph",style),"insert a second paragraph");
paragraph.marginTop(8);
check(doc.applyParagraphLayout(0,2,paragraph),"update both paragraphs together");
TextParagraphStyle stored;
check(doc.getParagraphLayout(1,stored),"read back the second paragraph style");
<<< "second paragraph top margin", stored.marginTop() >>>;

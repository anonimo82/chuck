// SCR-10.04: indent Folio Paragraph.
@import "../../../tools/multimedia/text/TextFolioLayout.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolio folio;
TextPage page;
TextDocument doc;
TextStyle style;
style.fontSize(8);
page.width(96);
page.height(80);
check(doc.addParagraph("Layout study",style) && folio.insertPage(0,doc,page),"create the first page");
TextParagraphStyle indent;
indent.marginLeft(12);
check(doc.setParagraphLayout(0,indent) && folio.insertPage(1,doc,page),"place an indented paragraph on another page");
TextDocument saved;
TextPage details;
check(folio.getPage(1,saved,details) && saved.getParagraphLayout(0,indent),"read the stored layout");
<<< "left indent", indent.marginLeft() >>>;

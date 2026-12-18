// SCR-06.03: divide Folio Into Sections.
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
check(doc.setParagraphText(0,"Second page") && folio.insertPage(1,doc,page),"insert another page");
check(folio.insertPage(2,doc,page) && folio.section(0,1,1,"Intro-") && folio.section(1,2,1,"Body-"),"split three pages into two sections");
<<< folio.label(0), folio.label(1), folio.label(2) >>>;

// SCR-06.02: prefix Folio Page Labels.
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
check(folio.section(0,2,1,"Appendix-"),"prefix labels for the section");
<<< folio.label(0), folio.label(1) >>>;

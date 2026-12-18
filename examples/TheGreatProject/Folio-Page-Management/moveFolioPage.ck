// SCR-02.04: move Folio Page.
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
check(folio.movePage(1,0),"move second page before first");
TextDocument readback;
TextPage saved;
check(folio.getPage(0,readback,saved),"read back the first page");
<<< "first page after move", readback.paragraphText(0) >>>;

// SCR-04.02: render Facing Folio Pages.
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
int rgba[199*80*4];
check(folio.exportPages(0,1,7,0,rgba),"render two pages with a seven-pixel gutter");
<<< "gutter alpha", rgba[96*4+3] >>>;

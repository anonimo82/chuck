// SCR-04.01: render Single Folio Page.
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
int rgba[96*80*4];
check(folio.exportPages(0,-1,0,0,rgba),"render one page to RGBA");
<<< "RGBA buffer length", rgba.size() >>>;

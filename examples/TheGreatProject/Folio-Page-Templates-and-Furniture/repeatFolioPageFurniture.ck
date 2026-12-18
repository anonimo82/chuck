// SCR-05.01: repeat Folio Page Furniture.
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
TextPage layout;
layout.width(96);
layout.height(80);
check(layout.setHeader("Study",style,14) && layout.setFooter("Page {page}",style,14) && folio.applyTemplate(0,2,layout),"apply recurring furniture to both pages");
int rgba[96*80*4];
check(folio.exportPages(0,-1,0,0,rgba),"render the formatted page");
<<< "rendered RGBA values", rgba.size() >>>;

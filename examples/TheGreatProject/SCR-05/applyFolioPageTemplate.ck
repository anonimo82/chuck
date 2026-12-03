// SCR-05.04: apply Folio Page Template.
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
layout.marginLeft(12);
check(folio.applyTemplate(0,2,layout),"reuse the template on both pages");
TextDocument readback;
TextPage saved;
check(folio.getPage(0,readback,saved),"read back the first page");
<<< "applied left margin", saved.marginLeft() >>>;

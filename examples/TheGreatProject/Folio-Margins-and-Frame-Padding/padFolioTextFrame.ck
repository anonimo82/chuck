// SCR-10.01: pad Folio Text Frame.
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
TextFrame frame;
TextContainer bounds;
bounds.paddingLeft(4);
bounds.paddingTop(3);
check(frame.setGeometry(24,28,56,36) && frame.setContainer(bounds),"set internal frame padding");
check(folio.addText(0,frame,doc)==0,"attach padded text");
int rgba[96*80*4];
check(folio.exportPages(0,-1,0,0,rgba),"render the formatted page");
<<< "rendered RGBA values", rgba.size() >>>;

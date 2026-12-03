// SCR-10.03: space Folio Frame Contents.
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
check(frame.setGeometry(24,28,60,32),"set text frame geometry");
TextDocument caption;
check(caption.addParagraph("Caption",style) && folio.addText(0,frame,caption)==0,"attach a caption");
check(folio.layerStyle(0,0,1,1,0,0,1,0,2),"reserve two pixels of layer inset");
int rgba[96*80*4];
check(folio.exportPages(0,-1,0,0,rgba),"render the formatted page");
<<< "rendered RGBA values", rgba.size() >>>;

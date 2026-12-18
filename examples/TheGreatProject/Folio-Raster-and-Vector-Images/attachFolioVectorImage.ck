// SCR-09.02: attach Folio Vector Image.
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
VectorImage graphic;
TextFrame frame;
check(graphic.create(12,12) && graphic.addRect(0,0,12,12,0x0000ff,1.0) &&
      frame.setGeometry(24,28,12,12) && TextFolioLayout.vector(folio,0,frame,graphic)==0,"insert vector artwork");
int rgba[96*80*4];
check(folio.exportPages(0,-1,0,0,rgba),"render the layers");
(30*96+26)*4 => int offset;
<<< "pixel RGB", rgba[offset], rgba[offset+1], rgba[offset+2] >>>;

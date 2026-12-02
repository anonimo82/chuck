// SCR-07.04: set Folio Layer Opacity.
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
frame.setGeometry(24,28,12,12);
RasterImage red;
check(red.create(1,1) && red.fill(255,0,0,255) && TextFolioLayout.raster(folio,0,frame,red)==0,"insert red raster layer");
check(folio.layerStyle(0,0,1,1,0,0,0.5,0,0),"render at half opacity");
int rgba[96*80*4];
check(folio.exportPages(0,-1,0,0,rgba),"render the layers");
(30*96+26)*4 => int offset;
<<< "pixel RGB", rgba[offset], rgba[offset+1], rgba[offset+2] >>>;

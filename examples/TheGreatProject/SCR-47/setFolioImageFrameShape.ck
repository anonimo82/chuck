// SCR-47.03: set Folio Image Frame Shape.
@import "../../../tools/multimedia/text/TextFolioImage.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolio folio;
TextPage page;
TextDocument blank;
TextFrame frame;
page.width(64);
page.height(64);
check(folio.insertPage(0,blank,page) && frame.setGeometry(0,0,16,16),"prepare an image frame");
RasterImage image;
check(image.importPixels(2,2,[255,0,0,255,0,0,255,255,255,0,0,255,0,0,255,255]),"prepare a two-color source");
check(TextFolioLayout.raster(folio,0,frame,image)==0,"attach source");
check(folio.layerStyle(0,0,1,1,0,1,1,0,0),"clip the frame to an ellipse");
int rgba[64*64*4];
check(folio.exportPages(0,-1,0,0,rgba),"render ellipse");
<<< "corner and center green", rgba[1], rgba[(8*64+8)*4+1] >>>;

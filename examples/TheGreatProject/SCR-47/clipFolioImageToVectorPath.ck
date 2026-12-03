// SCR-47.01: clip Folio Image To Vector Path.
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
VectorImage clip;
check(clip.create(2,2) && clip.addRect(0,0,1,2,0xffffff,1.0) &&
      TextFolioImage.clipped(folio,0,frame,image,clip)==0,"clip to the vector rectangle");
int rgba[64*64*4];
check(folio.exportPages(0,-1,0,0,rgba),"render folio");
(8*64+3)*4=>int left;
(8*64+12)*4=>int right;
<<< "green channel outside or inside the mask", rgba[left+1], rgba[right+1] >>>;

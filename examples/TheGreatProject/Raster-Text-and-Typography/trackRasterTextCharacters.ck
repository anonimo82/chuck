// GIM-28.09: increase the letter spacing of raster text.
@import "TextIO";
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextDocument document;
TextStyle style;
style.letterSpacing(4);
check(style.letterSpacing()==4 && document.addParagraph("Text",style),"use the requested font style");
RasterImage image;
int pixels[96*48*4];
check(document.exportPixels(96,48,-1,pixels) && image.importPixels(96,48,pixels),"rasterize the document into RGBA");
0=>int ink;
for(3=>int i;i<pixels.size();4+=>i) if(pixels[i]>0) ink++;
check(ink>0,"find visible text pixels");
<<< "visible rasterized text samples",ink >>>;

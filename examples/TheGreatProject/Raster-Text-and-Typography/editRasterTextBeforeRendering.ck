// GIM-28.02: edit source text before updating its raster image.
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
check(document.addParagraph("Before",style) && document.setParagraphText(0,"After"),"replace the paragraph");
RasterImage image;
int pixels[96*48*4];
check(document.exportPixels(96,48,-1,pixels) && image.importPixels(96,48,pixels),"rasterize the document into RGBA");
0=>int ink;
for(3=>int i;i<pixels.size();4+=>i) if(pixels[i]>0) ink++;
check(ink>0,"find visible text pixels");
check(document.paragraphText(0)=="After","confirm the source edit");
<<< "updated text and visible pixels",document.paragraphText(0),ink >>>;

// GIM-28.10: indent the first line before rendering.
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
TextParagraphStyle paragraph;
check(paragraph.indent(12)>0 && document.addParagraph("Indented text",style) &&
      document.setParagraphLayout(0,paragraph),"apply paragraph layout");
RasterImage image;
int pixels[96*48*4];
check(document.exportPixels(96,48,-1,pixels) && image.importPixels(96,48,pixels),"rasterize the document into RGBA");
0=>int ink;
for(3=>int i;i<pixels.size();4+=>i) if(pixels[i]>0) ink++;
check(ink>0,"find visible text pixels");
<<< "visible rasterized text samples",ink >>>;

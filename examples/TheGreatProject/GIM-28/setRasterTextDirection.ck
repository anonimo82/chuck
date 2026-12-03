// GIM-28.11: render a paragraph with right-to-left base direction.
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
check(paragraph.direction(2)>0 && document.addParagraph("שלום",style) &&
      document.setParagraphLayout(0,paragraph),"apply paragraph layout");
RasterImage image;
int pixels[96*48*4];
check(document.exportPixels(96,48,-1,pixels) && image.importPixels(96,48,pixels),"rasterize the document into RGBA");
0=>int ink;
for(3=>int i;i<pixels.size();4+=>i) if(pixels[i]>0) ink++;
check(ink>0,"find visible text pixels");
<<< "visible rasterized text samples",ink >>>;

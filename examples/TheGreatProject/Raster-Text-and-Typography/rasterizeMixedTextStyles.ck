// GIM-28.06: rasterize a paragraph with distinct inline text styles.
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
check(document.addParagraph("Plain ",style),"add the base text");
TextRun run;
TextStyle accent;
accent.color(0x0066cc);
accent.weight(700);
check(run.set("bold",accent) && document.appendRun(0,run),"append a bold colored run");
RasterImage image;
int pixels[96*48*4];
check(document.exportPixels(96,48,-1,pixels) && image.importPixels(96,48,pixels),"rasterize the document into RGBA");
0=>int ink;
for(3=>int i;i<pixels.size();4+=>i) if(pixels[i]>0) ink++;
check(ink>0,"find visible text pixels");
check(document.runCount(0)==1,"retain the independently styled run");
<<< "visible rasterized text samples",ink >>>;

// GIM-28.01: rasterize editable source text into a named image layer.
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
check(document.addParagraph("Title",style),"create the editable text source");
RasterImage image;
int pixels[96*48*4];
check(document.exportPixels(96,48,-1,pixels) && image.importPixels(96,48,pixels),"rasterize the document into RGBA");
0=>int ink;
for(3=>int i;i<pixels.size();4+=>i) if(pixels[i]>0) ink++;
check(ink>0,"find visible text pixels");
RasterLayers layers;
check(layers.addLayer(image,"Title",0,0)==0 && layers.layerName(0)=="Title","add the rasterized text to the image stack");
<<< "text layer and visible pixels",layers.layerName(0),ink >>>;

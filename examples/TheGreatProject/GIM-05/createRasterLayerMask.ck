// GIM-05.01: create a uniform layer mask.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
RasterLayers layers;
check(image.importPixels(2,1,[200,30,40,255,50,60,70,128]) &&
      layers.addLayer(image,"Foreground",0,0)==0,"create one two-pixel layer");
float coverage[2];
check(layers.createMask(0,0.5,0) && layers.exportMask(0,coverage) &&
      Math.fabs(coverage[0]-0.5)<0.003,"create and read half coverage");
<<< "quantized mask coverage",coverage[0] >>>;

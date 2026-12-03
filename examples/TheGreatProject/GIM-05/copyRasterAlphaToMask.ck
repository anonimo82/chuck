// GIM-05.08: initialize mask coverage from layer alpha.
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
check(layers.maskFromAlpha(0,0) && layers.exportMask(0,coverage) &&
      coverage[0]==1.0 && Math.fabs(coverage[1]-128.0/255)<0.00001,"transfer the raw alpha bytes");
<<< "mask coverage from both alpha samples",coverage[0],coverage[1] >>>;

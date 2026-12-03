// GIM-05.04: copy a mask to another layer with independent storage.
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
check(layers.importMask(0,[0.0,1.0],0),"add a mask with one transparent pixel");
float coverage[2];
check(layers.addLayer(image,"Copy target",0,0)==1 && layers.copyMask(0,1,0) &&
      layers.invertMask(0) && layers.exportMask(1,coverage),"copy the mask before inverting its source");
check(coverage[0]==0.0 && coverage[1]==1.0,"preserve the target mask");
<<< "copied coverage",coverage[0],coverage[1] >>>;

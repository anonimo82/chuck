// GIM-05.03: invert mask coverage.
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
check(layers.invertMask(0) && layers.exportMask(0,coverage) &&
      coverage[0]==1.0 && coverage[1]==0.0,"swap opaque and transparent mask positions");
<<< "inverted coverage",coverage[0],coverage[1] >>>;

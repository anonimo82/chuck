// GIM-05.05: delete a mask without baking its coverage.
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
check(layers.removeMask(0) && layers.maskEnabled(0)==-1,"remove the mask");
RasterImage result;
check(layers.render(result,0,0,2,1,0),"render both layer pixels");
check(result.pixelAt(0,0,3)==255,"recover the unmasked pixel alpha");
<<< "alpha after mask removal",result.pixelAt(0,0,3) >>>;

// GIM-05.02: bake a mask into the layer alpha.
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
RasterImage baked;
check(layers.applyMask(0,1) && layers.maskEnabled(0)==-1 &&
      layers.getLayerImage(0,baked,0),"bake the mask and remove it from the layer");
check(baked.pixelAt(0,0,3)==0 && baked.pixelAt(1,0,3)==128,"check baked alpha bytes");
<<< "baked alpha",baked.pixelAt(0,0,3),baked.pixelAt(1,0,3) >>>;

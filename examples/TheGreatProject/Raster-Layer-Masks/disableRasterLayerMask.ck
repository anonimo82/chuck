// GIM-05.07: temporarily render without mask coverage.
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
check(layers.setMaskEnabled(0,0) && layers.maskEnabled(0)==0,"disable the mask");
RasterImage result;
check(layers.render(result,0,0,2,1,0),"render both layer pixels");
check(result.pixelAt(0,0,3)==255,"ignore the disabled mask during rendering");
<<< "alpha with the mask disabled",result.pixelAt(0,0,3) >>>;

// GIM-02.13: flatten the visible content into a single raster layer.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterLayers layers;
RasterImage red;
check(red.importPixels(1,1,[255,0,0,255]),"prepare one opaque red pixel");
RasterImage blue;
check(blue.importPixels(1,1,[0,0,255,255]),"prepare one opaque blue pixel");
check(layers.addLayer(red,"Red",0,0)==0 &&
      layers.addLayer(blue,"Blue",0,0)==1,"stack blue above red");

check(layers.setLayerVisible(0,0) && layers.flatten(1) &&
      layers.layerCount()==1,"discard the hidden red layer and flatten the visible blue layer");
RasterImage result;
int origin[2];
check(layers.renderFit(result,origin,0),"render to the visible bounds");
check(result.pixelAt(0,0,2)==255,"verify the flattened color");
<<< "flattened layer and output blue",layers.layerName(0),result.pixelAt(0,0,2) >>>;

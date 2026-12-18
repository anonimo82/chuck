// GIM-02.02: remove a layer from a stack.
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
check(layers.removeLayer(1) && layers.layerCount()==1 && layers.layerName(0)=="Red","delete the top blue layer");
<<< "remaining layer",layers.layerName(0) >>>;

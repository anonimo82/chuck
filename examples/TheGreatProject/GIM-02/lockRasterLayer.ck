// GIM-02.07: protect a raster layer against edits.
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
check(layers.addLayer(red,"Red",0,0)==0,"add the first layer");
check(layers.setLayerLocked(0,1) && !layers.setLayerPosition(0,3,4),"reject a positional edit on a locked layer");
<<< "layer lock status",layers.layerLocked(0) >>>;

// GIM-02.04: set and retrieve a layer name.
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
check(layers.setLayerName(0,"Foreground") && layers.layerName(0)=="Foreground","rename the layer");
<<< "new layer name",layers.layerName(0) >>>;

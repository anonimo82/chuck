// GIM-02.01: add an independent image buffer to a layer stack.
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
check(layers.layerCount()==1 && layers.layerName(0)=="Red","inspect the first layer");
<<< "layer count and name",layers.layerCount(),layers.layerName(0) >>>;

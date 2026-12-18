// GIM-02.08: move a layer in canvas coordinates.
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

check(layers.setLayerPosition(0,-3,6),"move the layer to a new offset");
int position[2];
check(layers.layerPosition(0,position) && position[0]==-3 && position[1]==6,"retrieve the new position");
<<< "layer X and Y",position[0],position[1] >>>;

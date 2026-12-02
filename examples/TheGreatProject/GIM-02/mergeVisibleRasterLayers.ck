// GIM-02.12: merge the visible layers while retaining a hidden layer.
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

check(layers.addLayer(red,"Hidden reference",1,0)==2 &&
      layers.setLayerVisible(2,0),"add a third layer and hide it");
check(layers.mergeVisible(1) && layers.layerCount()==2 &&
      layers.layerName(0)=="Hidden reference" && !layers.layerVisible(0),"keep the hidden layer beside the merged result");
<<< "retained hidden layer and merged layer",layers.layerName(0),layers.layerName(1) >>>;

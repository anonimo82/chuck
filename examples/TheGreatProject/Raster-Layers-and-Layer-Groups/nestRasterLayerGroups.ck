// GIM-02.10: build a hierarchy of raster layer groups.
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
check(layers.addGroup("Scene",-1)==1 && layers.addGroup("Foreground",1)==2 &&
      layers.setLayerParent(0,2),"nest a group and assign the layer");
check(layers.layerParent(0)==2 && layers.layerParent(2)==1,"follow both parent links");
<<< "group hierarchy",layers.layerName(1),layers.layerName(2),layers.layerName(0) >>>;

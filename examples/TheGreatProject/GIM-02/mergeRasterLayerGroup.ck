// GIM-02.11: render and replace one group with a single layer.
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

check(layers.addGroup("Artwork",-1)==2 && layers.setLayerParent(0,2) &&
      layers.setLayerParent(1,2),"prepare a group containing both colors");
check(layers.mergeGroup(2,1) && layers.layerCount()==1 && !layers.isGroup(0),"replace the group with raster pixels");
RasterImage result;
int origin[2];
check(layers.renderFit(result,origin,0),"render to the visible bounds");
check(result.pixelAt(0,0,2)==255,"keep the top blue pixel");
<<< "blue channel of the merged group",result.pixelAt(0,0,2) >>>;

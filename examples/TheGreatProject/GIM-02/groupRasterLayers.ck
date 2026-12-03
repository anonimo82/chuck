// GIM-02.09: put two raster layers under a common group.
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
      layers.setLayerParent(1,2) && layers.childCount(2)==2,"group the red and blue layers");
<<< "group name and children",layers.layerName(2),layers.childCount(2) >>>;

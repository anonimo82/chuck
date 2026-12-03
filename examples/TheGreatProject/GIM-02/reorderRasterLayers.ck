// GIM-02.05: change which overlapping layer paints on top.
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
check(layers.moveLayer(0,1),"bring the red layer above the blue layer");
RasterImage result;
int origin[2];
check(layers.renderFit(result,origin,0),"render to the visible bounds");
check(result.pixelAt(0,0,0)==255,"sample the new top layer");
<<< "top layer and output red",layers.layerName(1),result.pixelAt(0,0,0) >>>;

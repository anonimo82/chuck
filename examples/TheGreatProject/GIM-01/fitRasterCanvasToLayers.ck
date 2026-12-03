// GIM-01.12: fit an output canvas around positioned layers.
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
check(layers.addLayer(red,"Red",-2,3)==0 && layers.addLayer(blue,"Blue",1,5)==1,"place two separated layers");
RasterImage result;
int origin[2];
check(layers.renderFit(result,origin,0),"render to the visible bounds");
check(origin[0]==-2 && origin[1]==3 && result.width()==4 && result.height()==3,"measure the union of layer bounds");
<<< "world origin and fitted size",origin[0],origin[1],result.width(),result.height() >>>;

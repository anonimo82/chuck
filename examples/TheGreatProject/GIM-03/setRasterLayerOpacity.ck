// GIM-03.02: scale the source layer alpha with layer opacity.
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

check(layers.setLayerOpacity(1,0.5),"set the top blue layer to half opacity");
RasterImage result;
int origin[2];
check(layers.renderFit(result,origin,0),"render to the visible bounds");
check(Math.fabs(result.pixelAt(0,0,0)-128)<=1 &&
      Math.fabs(result.pixelAt(0,0,2)-128)<=1,"blend red and blue at half opacity");
<<< "red and blue channels",result.pixelAt(0,0,0),result.pixelAt(0,0,2) >>>;

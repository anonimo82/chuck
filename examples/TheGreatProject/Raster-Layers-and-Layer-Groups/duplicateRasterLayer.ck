// GIM-02.03: duplicate a layer and edit only its copy.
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
RasterImage result;
check(layers.duplicateLayer(0)==1 && layers.getLayerImage(1,result,0),"copy the layer");
check(result.setPixel(0,0,0,0,255,255) && layers.setLayerImage(1,result,1) &&
      layers.getLayerImage(0,result,1) && result.pixelAt(0,0,0)==255,"edit the duplicate and verify the source is unchanged");
<<< "source layer red channel",result.pixelAt(0,0,0) >>>;

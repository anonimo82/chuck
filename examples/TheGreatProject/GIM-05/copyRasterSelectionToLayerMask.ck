// GIM-05.09: use selection coverage as a layer mask.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
RasterLayers layers;
check(image.importPixels(2,1,[200,30,40,255,50,60,70,128]) &&
      layers.addLayer(image,"Foreground",0,0)==0,"create one two-pixel layer");
float selection[2];
check(RasterIO.selectShape(2,1,1.0,0.0,1.0,1.0,0,selection) &&
      layers.importMask(0,selection,0),"import a one-pixel selection into the mask");
RasterImage result;
check(layers.render(result,0,0,2,1,0),"render both layer pixels");
check(result.pixelAt(0,0,3)==0 && result.pixelAt(1,0,3)==128,"restrict visibility to the selected pixel");
<<< "alpha of unselected and selected pixels",result.pixelAt(0,0,3),result.pixelAt(1,0,3) >>>;

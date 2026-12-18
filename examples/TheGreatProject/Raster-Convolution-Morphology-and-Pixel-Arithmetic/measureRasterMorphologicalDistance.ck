// GIM-23.04: encode capped Manhattan distances to foreground in the red channel.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(5,1,[0,0,0,255,0,0,0,255,255,255,255,255,0,0,0,255,0,0,0,255]), "import the source pixels");
float coverage[5];
check(RasterIO.fillSelection(5,1,1.0,coverage), "select the canvas");
check(image.morphologyRaster(coverage,2,2,0,0.5,1.0), "measure distance to thresholded foreground");
check(image.pixelAt(0,0,0)==255 && image.pixelAt(1,0,0)==128 && image.pixelAt(2,0,0)==0, "distance at two, one and zero steps");
<<< "distance at two, one and zero steps", image.pixelAt(0,0,0),image.pixelAt(1,0,0),image.pixelAt(2,0,0) >>>;

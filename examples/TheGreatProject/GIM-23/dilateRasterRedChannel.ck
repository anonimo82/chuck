// GIM-23.02: grow a bright red region by a one-pixel radius.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.morphologyRaster(coverage,0,1,0,0.5,1.0), "dilate the red component");
check(image.pixelAt(0,0,0)==255 && image.pixelAt(2,0,0)==255 && image.pixelAt(0,0,1)==0, "expanded red and unchanged green");
<<< "expanded red and unchanged green", image.pixelAt(0,0,0),image.pixelAt(0,0,1) >>>;

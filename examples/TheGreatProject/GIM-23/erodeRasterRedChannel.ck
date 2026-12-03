// GIM-23.03: shrink a red channel mask by one pixel.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,3,[255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255]), "import the source pixels");
float coverage[9];
check(RasterIO.fillSelection(3,3,1.0,coverage), "select the canvas");
check(image.morphologyRaster(coverage,1,1,0,0.5,1.0), "erode against a zero outside boundary");
check(image.pixelAt(0,0,0)==0 && image.pixelAt(1,1,0)==255, "eroded border and retained center");
<<< "eroded border and retained center", image.pixelAt(0,0,0),image.pixelAt(1,1,0) >>>;

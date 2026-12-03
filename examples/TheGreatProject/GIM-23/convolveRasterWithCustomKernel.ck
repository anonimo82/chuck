// GIM-23.01: smooth a raster with a custom weighted kernel.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,200,200,200,255,0,0,0,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.convolveRaster(coverage,3,1,1,0,[1.0,2.0,1.0],4.0,0.0,1.0,1,0), "apply the explicit horizontal kernel");
check(image.pixelAt(0,0,0)==50 && image.pixelAt(1,0,0)==100, "kernel response at the shoulder and center");
<<< "kernel response at the shoulder and center", image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;

// GIM-23.11: propagate the RGB of the local maximum while preserving alpha.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,128,255,100,50,255,0,0,0,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.propagateValues(coverage,0,1,0,0.0,1.0), "propagate based on maximum red");
check(image.pixelAt(0,0,0)==255 && image.pixelAt(0,0,1)==100 && image.pixelAt(0,0,3)==128, "propagated red and green and retained alpha");
<<< "propagated red and green and retained alpha", image.pixelAt(0,0,0),image.pixelAt(0,0,1),image.pixelAt(0,0,3) >>>;

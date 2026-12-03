// GIM-22.04: highlight an intensity step with the Prewitt operator.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,0,0,0,255,255,255,255,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(3,1,1.0,coverage), "select the canvas");
check(image.detectEdges(coverage,3,1,1.0,1.0,1.0,0), "compute edge responses");
check(image.pixelAt(1,0,1)>image.pixelAt(0,0,1) && image.pixelAt(1,0,3)==255, "edge red and green responses");
<<< "edge red and green responses", image.pixelAt(1,0,0),image.pixelAt(1,0,1) >>>;

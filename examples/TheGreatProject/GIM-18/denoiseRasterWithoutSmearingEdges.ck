// GIM-18.05: use a bilateral filter to reduce noise while preserving a sharp edge.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(5,1,[30,30,30,255,55,55,55,255,30,30,30,255,220,220,220,255,220,220,220,255]), "import the source pixels");
float coverage[5];
check(RasterIO.fillSelection(5,1,1.0,coverage), "select the canvas");
check(image.filterSpatial(coverage,7,1,1.0,[1.0,0.12]), "run a bilateral filter");
check(image.pixelAt(1,0,0)<55 && image.pixelAt(3,0,0)>200 && image.pixelAt(2,0,0)<80, "noisy sample and the two sides of the edge");
<<< "noisy sample and the two sides of the edge", image.pixelAt(1,0,0),image.pixelAt(2,0,0),image.pixelAt(3,0,0) >>>;

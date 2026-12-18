// GIM-18.07: reconstruct a missing odd row from its neighboring even rows.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,3,[20,20,20,255,255,255,255,255,180,180,180,255]), "import the source pixels");
float coverage[3];
check(RasterIO.fillSelection(1,3,1.0,coverage), "select the canvas");
check(image.filterDetail(coverage,3,1,1.0), "interpolate the odd row");
check(image.pixelAt(0,0,0)==20 && image.pixelAt(0,1,0)==100 && image.pixelAt(0,2,0)==180, "even, reconstructed odd and even rows");
<<< "even, reconstructed odd and even rows", image.pixelAt(0,0,0),image.pixelAt(0,1,0),image.pixelAt(0,2,0) >>>;

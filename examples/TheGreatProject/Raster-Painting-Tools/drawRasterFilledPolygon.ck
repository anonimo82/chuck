// GIM-10.11: paint a triangle using polygon coverage.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(16,16),"create a transparent canvas");
float coverage[256];
check(RasterIO.selectPolygon(16,16,[2.0,2.0,12.0,2.0,2.0,12.0],coverage) &&
      image.paintSelection(coverage,80,20,200,1.0,0),"fill a triangular selection");
check(image.pixelAt(4,4,3)==255 && image.pixelAt(10,10,3)==0,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(4,4,3),image.pixelAt(10,10,3) >>>;

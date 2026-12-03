// GIM-10.10: paint an ellipse using selection coverage.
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
check(RasterIO.selectShape(16,16,2,5,12,6,1,coverage) &&
      image.paintSelection(coverage,80,20,200,1.0,0),"fill an elliptical selection");
check(image.pixelAt(8,8,3)==255 && image.pixelAt(2,5,3)==0,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(8,8,3),image.pixelAt(2,5,3) >>>;

// GIM-13.02: clone a repeating donor pattern with periodic borders.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
RasterImage donor;
check(donor.importPixels(2,1,[255,0,0,255,0,0,255,255]),"prepare a two-color clone source");
float coverage[4];
check(RasterIO.fillSelection(4,1,1.0,coverage),"select the entire destination");
check(image.create(4,1) &&
      image.cloneSelection(donor,coverage,[1.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0],1.0,0,0,2),"wrap the clone source at its borders");
check(image.pixelAt(2,0,0)==255 && image.pixelAt(3,0,2)==255,"repeat the donor beyond its original width");
<<< "red and blue in the repeated clone",image.pixelAt(2,0,0),image.pixelAt(3,0,2) >>>;

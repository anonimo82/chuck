// GIM-01.02: make an independent raster copy.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
RasterImage copy;
check(image.importPixels(1,1,[200,50,25,255]) && copy.copyFrom(image,0),"copy a one-pixel image");
check(copy.setPixel(0,0,0,0,0,0) && image.pixelAt(0,0,0)==200,"keep the source intact after editing the copy");
<<< "source and copy red channels",image.pixelAt(0,0,0),copy.pixelAt(0,0,0) >>>;

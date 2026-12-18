// GIM-01.06: enlarge an image with nearest-neighbor sampling.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(2,1,[255,0,0,255,0,0,255,255]),"create red and blue pixels");
check(image.resize(4,2) && image.pixelAt(1,1,0)==255 && image.pixelAt(2,1,2)==255,
      "replicate both source pixels");
<<< "resampled width and height",image.width(),image.height() >>>;

// GIM-18.03: remove an isolated noise spike using thresholded median denoising.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[80,80,80,255,240,240,240,255,80,80,80,255]),"prepare a noise spike on a uniform signal");
check(image.filterSpatial([1.0,1.0,1.0],2,1,1.0,[0.2]),"filter the input pixels");
check(image.pixelAt(1,0,0)==80 && image.pixelAt(0,0,0)==80,"verify the result");
<<< "result",image.pixelAt(1,0,0) >>>;

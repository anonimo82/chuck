// GIM-17.10: soft-threshold multiscale wavelet detail.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]),"prepare a bright center sample");
check(image.filterTransform([1.0,1.0,1.0],1,1,1.0,1.0),"filter the input pixels");
check(image.pixelAt(1,0,0)==128,"verify the result");
<<< "result",image.pixelAt(1,0,0) >>>;

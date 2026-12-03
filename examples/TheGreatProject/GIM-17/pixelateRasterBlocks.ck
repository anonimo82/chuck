// GIM-17.13: replace neighboring pixels with block averages.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]),"prepare a bright center sample");
float emptyParams[0];
check(image.filterSpatial([1.0,1.0,1.0],6,2,1.0,emptyParams),"filter the input pixels");
check(image.pixelAt(1,0,0)==128 && image.pixelAt(0,0,0)==128,"verify the result");
<<< "result",image.pixelAt(1,0,0) >>>;

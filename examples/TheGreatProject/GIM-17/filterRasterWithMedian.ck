// GIM-17.03: remove an impulse with a median filter.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]),"prepare a bright center sample");
check(image.filterSpatial([0.0,1.0,0.0],2,1,1.0,[0.0]),"filter the input pixels");
check(image.pixelAt(1,0,0)==0,"verify the result");
<<< "result",image.pixelAt(1,0,0) >>>;

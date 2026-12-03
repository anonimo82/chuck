// GIM-17.02: preserve edges by excluding unlike neighbors from the blur.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]),"prepare a bright center sample");
check(image.filterSpatial([0.0,1.0,0.0],1,1,1.0,[1.0,0.1]),"filter the input pixels");
check(image.pixelAt(1,0,0)==255,"verify the result");
<<< "result",image.pixelAt(1,0,0) >>>;

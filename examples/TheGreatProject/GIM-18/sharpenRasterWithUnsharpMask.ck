// GIM-18.01: increase local contrast with an unsharp mask.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,128,128,128,255,0,0,0,255]),"prepare a soft gray peak");
check(image.filterSpatial([0.0,1.0,0.0],8,1,1.0,[1.0]),"filter the input pixels");
check(image.pixelAt(1,0,0)>128,"verify the result");
<<< "result",image.pixelAt(1,0,0) >>>;

// GIM-17.07: approximate optical blur with a disk-shaped aperture.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,255,255,255,255,0,0,0,255]),"prepare a bright center sample");
check(image.blurRadiusMap([1.0,1.0,1.0],[0.0,1.0,0.0],1,1,1.0),"filter the input pixels");
check(image.pixelAt(1,0,0)==153,"verify the result");
<<< "result",image.pixelAt(1,0,0) >>>;

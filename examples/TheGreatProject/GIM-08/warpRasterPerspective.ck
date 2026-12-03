// GIM-08.11: warp pixels with a projective denominator.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(5,3) && image.setPixel(2,1,255,0,0,255),"place a red marker");
[1.0,0.0,0.5,0.0,1.0,0.0,-0.25,0.0,1.0] @=> float inverse[];
check(image.warpMatrix(5,3,inverse,0,0),"apply the inverse homography");
check(image.pixelAt(1,1,0)==255 && image.pixelAt(2,1,3)==0,"find the marker after the perspective warp");
<<< "marker red at destination (1, 1)",image.pixelAt(1,1,0) >>>;

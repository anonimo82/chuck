// GIM-08.02: rotate a raster image around a pixel-center pivot.
@import "RasterIO";
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(5,5) && image.setPixel(1,1,255,0,0,255),"place a red marker at (1, 1)");
MediaTransform2D transform;
check(transform.translate(-2.0,-2.0) && transform.rotate(pi/3.0) && transform.translate(2.0,2.0),"construct a forward transform");
check(transform.invert(),"convert it to destination-to-source coordinates");
float inverse[9];
for(0=>int i;i<inverse.size();i++) transform.matrixAt(i)=>inverse[i];
check(image.warpMatrix(5,5,inverse,0,0),"warp the image with nearest-neighbor sampling");
check(image.pixelAt(2,1,0)==255,"find the transformed red marker");
<<< "red at output (2, 1)",image.pixelAt(2,1,0) >>>;

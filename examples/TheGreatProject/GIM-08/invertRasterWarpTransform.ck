// GIM-08.15: invert a forward transform for inverse raster sampling.
@import "RasterIO";
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
MediaTransform2D transform;
check(transform.translate(1,0) && transform.invert() &&
      transform.mapX(1,0)==0,"map destination X = 1 back to source X = 0");
float inverse[9];
for(0=>int i;i<inverse.size();i++) transform.matrixAt(i)=>inverse[i];
check(image.importPixels(1,1,[255,0,0,255]) && image.warpMatrix(2,1,inverse,0,0),"place the marker with inverse sampling");
check(image.pixelAt(1,0,0)==255 && image.pixelAt(0,0,3)==0,"confirm the rightward placement");
<<< "alpha at the old position and red at the new position",image.pixelAt(0,0,3),image.pixelAt(1,0,0) >>>;

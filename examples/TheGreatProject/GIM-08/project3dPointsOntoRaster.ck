// GIM-08.12: project points with depth onto a raster canvas.
@import "RasterIO";
@import "MediaGeometry";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
// Homogeneous w = z + 1 gives the farther point a smaller screen coordinate.
[1.0,0.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,1.0] @=> float projection[];
float nearPoint[3],farPoint[3];
check(MediaGeometry.projectPoint(projection,6,6,1,nearPoint) &&
      MediaGeometry.projectPoint(projection,6,6,2,farPoint),"project two points with the same X and Y");
check(image.create(8,8) && image.setPixel(nearPoint[0] $ int,nearPoint[1] $ int,255,0,0,255) &&
      image.setPixel(farPoint[0] $ int,farPoint[1] $ int,0,0,255,255),"plot both projected points");
check(image.pixelAt(3,3,0)==255 && image.pixelAt(2,2,2)==255,"check the depth-dependent positions");
<<< "near and far screen X coordinates",nearPoint[0],farPoint[0] >>>;

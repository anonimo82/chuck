// GIM-08.14: compare transparent and clamped warp borders.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
RasterImage clamped;
check(image.importPixels(1,1,[255,0,0,255]) && clamped.copyFrom(image,0),"prepare two matching sources");
[1.0,0.0,-1.0,0.0,1.0,0.0,0.0,0.0,1.0] @=> float inverse[];
check(image.warpMatrix(1,1,inverse,0,0) && clamped.warpMatrix(1,1,inverse,0,1),"sample outside with both border modes");
check(image.pixelAt(0,0,3)==0 && clamped.pixelAt(0,0,3)==255,"compare outside coverage");
<<< "transparent and clamped alpha",image.pixelAt(0,0,3),clamped.pixelAt(0,0,3) >>>;

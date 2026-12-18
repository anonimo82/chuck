// GIM-09.10: warp pixels using per-destination displacement samples.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[255,0,0,255,0,255,0,255,0,0,255,255]),"prepare three source pixels");
[-1.0,0.0,-1.0,0.0,-1.0,0.0] @=> float displacement[];
check(image.warpDisplacement(3,1,displacement,0,0),"sample the source one pixel to the left of each destination");
check(image.pixelAt(0,0,3)==0 && image.pixelAt(1,0,0)==255 && image.pixelAt(2,0,1)==255,"shift the visible content right");
<<< "alpha at the left edge and red at the center",image.pixelAt(0,0,3),image.pixelAt(1,0,0) >>>;

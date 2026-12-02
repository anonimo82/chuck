// GIM-07.12: sample path coverage into a raster selection.
@import "VectorIO";
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage pathImage;
check(pathImage.create(8,8),"create the path canvas");
check(pathImage.addPath("M 1 1 L 7 1 L 7 7 L 1 7 Z",0xc05030,1.0),"create the path geometry");

int bytes[64];
float coverage[64];
check(pathImage.exportAlpha(8,8,bytes) && RasterIO.selectionFromBytes(8,8,bytes,coverage),
      "convert rendered alpha to normalized coverage");
check(coverage[0]==0.0 && coverage[27]==1.0,"check coverage outside and inside the path");
<<< "outside and inside coverage",coverage[0],coverage[27] >>>;

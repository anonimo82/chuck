// GIM-07.13: rasterize a stroked open path.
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
check(pathImage.addPath("M 1 4 L 7 4",0xc05030,1.0),"create the path geometry");

check(pathImage.setShapeFill(0,-1,0.0) &&
      pathImage.setShapeStroke(0,0x228844,1.0,2.0),"stroke an open path with green paint");
int bytes[64];
float coverage[64];
RasterImage canvas;
check(pathImage.exportAlpha(8,8,bytes) && RasterIO.selectionFromBytes(8,8,bytes,coverage) &&
      canvas.create(8,8) && canvas.paintSelection(coverage,34,136,68,1.0,0),"paint the stroke into the raster canvas");
check(canvas.pixelAt(4,4,1)==136 && canvas.pixelAt(4,2,3)==0,"check the painted stroke");
<<< "stroke green and outside alpha",canvas.pixelAt(4,4,1),canvas.pixelAt(4,2,3) >>>;

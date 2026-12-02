// GIM-07.11: turn a binary raster selection into a compound path.
@import "VectorIO";
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float coverage[16];
int bytes[16];
VectorImage pathImage;
check(RasterIO.selectShape(4,4,1.0,1.0,2.0,2.0,0,coverage) &&
      RasterIO.selectionToBytes(4,4,coverage,bytes),"convert selected coverage into alpha bytes");
check(pathImage.importSelection(4,4,bytes,128,0xff0000,1.0) &&
      pathImage.shapeType(0)=="path","create an editable path from the selected runs");
<<< "SVG path",pathImage.getPath(0) >>>;

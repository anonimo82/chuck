// GIM-07.01: create an editable path for raster work.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage pathImage;
check(pathImage.create(8,8),"create the path canvas");
check(pathImage.addPath("M 1 1 L 7 1 L 7 7 L 1 7 Z",0xc05030,1.0),"create the path geometry");
check(pathImage.shapeType(0)=="path","create a path object");
<<< "SVG path",pathImage.getPath(0) >>>;

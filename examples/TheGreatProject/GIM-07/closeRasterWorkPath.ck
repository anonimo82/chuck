// GIM-07.08: close a path with an implicit segment back to its start.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage pathImage;
check(pathImage.create(8,8),"create the path canvas");
check(pathImage.addPath("M 1 1 L 7 1 L 7 7 L 1 7",0xc05030,1.0),"create the path geometry");
check(pathImage.setPath(0,"M 1 1 L 7 1 L 7 7 L 1 7 Z") && pathImage.getPath(0)=="M 1 1 L 7 1 L 7 7 L 1 7 Z","close the subpath with Z");
<<< "SVG path",pathImage.getPath(0) >>>;

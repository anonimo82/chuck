// GIM-07.09: reverse the direction of an editable path.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage pathImage;
check(pathImage.create(8,8),"create the path canvas");
check(pathImage.addPath("M 1 1 L 7 1 L 7 7",0xc05030,1.0),"create the path geometry");
check(pathImage.reversePath(0) && pathImage.getPath(0)=="M 7 7 L 7 1 L 1 1","swap the path endpoints");
<<< "SVG path",pathImage.getPath(0) >>>;

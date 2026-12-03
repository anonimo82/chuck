// GIM-07.03: remove a work path from the document.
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

check(pathImage.removeShape(0) && pathImage.shapes()==0,"delete the path");
<<< "remaining path count",pathImage.shapes() >>>;

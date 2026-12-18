// GLX-01.02: make an independent document copy.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addRect(8,8,16,12,0x356ac3,1.0),"add a blue rectangle");
VectorImage copy;
check(copy.copyFrom(image) && copy.removeShape(0),"copy and edit the duplicate");
check(image.shapes()==1 && copy.shapes()==0,"preserve the original rectangle");
<<< "shapes in the source and copy",image.shapes(),copy.shapes() >>>;

// GLX-07.04: reflect a shape across a vertical line.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(4,4,24,24,0xc05030,1.0),"create a rectangle");
check(image.scaleShape(0,-1.0,1.0,16,0),"reflect across x = 16");
float matrix[6];
check(image.getShapeTransform(0,matrix),"read the shape transform");
check(matrix[0]==-1.0 && matrix[4]==32,"keep the reflection line fixed");
<<< "x maps to 32 minus x",matrix[0],matrix[4] >>>;

// GLX-07.02: rotate a shape by 90 degrees.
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
check(image.rotateShape(0,90,0,0),"rotate around the origin");
float matrix[6];
check(image.getShapeTransform(0,matrix),"read the shape transform");
check(Math.fabs(matrix[0])<0.00001 && matrix[1]>0.99999,"map the X axis onto the Y axis");
<<< "transformed X axis",matrix[0],matrix[1] >>>;

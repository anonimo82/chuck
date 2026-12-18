// GLX-07.03: scale the axes independently.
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
check(image.scaleShape(0,2.0,0.5,0,0),"double width and halve height");
float matrix[6];
check(image.getShapeTransform(0,matrix),"read the shape transform");
check(matrix[0]==2.0 && matrix[3]==0.5,"read the horizontal and vertical scales");
<<< "scale factors",matrix[0],matrix[3] >>>;

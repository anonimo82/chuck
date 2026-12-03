// GLX-07.07: compose sequential transformations.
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
check(image.translateShape(0,3,4) && image.scaleShape(0,2,3,0,0),"translate, then scale about the canvas origin");
float matrix[6];
check(image.getShapeTransform(0,matrix),"read the shape transform");
check(matrix[4]==6 && matrix[5]==12,"scale the existing translation");
<<< "composed scale and translation",matrix[0],matrix[3],matrix[4],matrix[5] >>>;

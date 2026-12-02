// GLX-07.01: translate a shape in canvas units.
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
check(image.translateShape(0,6,9),"move right and down");
float matrix[6];
check(image.getShapeTransform(0,matrix),"read the shape transform");
check(matrix[4]==6 && matrix[5]==9,"confirm both translation components");
<<< "translation",matrix[4],matrix[5] >>>;

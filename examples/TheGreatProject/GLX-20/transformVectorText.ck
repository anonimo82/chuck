// GLX-20.06: rotate an editable text object around a pivot.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addText("Hi","Sans",16.0,400,0,2.0,2.0,0xc05030,1.0),"create an editable text object");
check(image.rotateShape(0,30,16,16),"rotate the text around the canvas center");
float matrix[6];
check(image.getShapeTransform(0,matrix) && Math.fabs(matrix[1]-0.5)<0.00001 &&
      image.getText(0)=="Hi","check the rotation and retain editable content");
<<< "rotated X axis",matrix[0],matrix[1] >>>;

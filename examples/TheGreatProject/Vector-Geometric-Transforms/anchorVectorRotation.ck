// GLX-07.05: rotate around a fixed pivot.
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
16.0=>float pivotX;
12.0=>float pivotY;
check(image.rotateShape(0,45,pivotX,pivotY),"rotate around the chosen pivot");
float matrix[6];
check(image.getShapeTransform(0,matrix),"read the shape transform");
matrix[0]*pivotX+matrix[2]*pivotY+matrix[4]=>float x;
matrix[1]*pivotX+matrix[3]*pivotY+matrix[5]=>float y;
check(Math.fabs(x-pivotX)<0.00001 && Math.fabs(y-pivotY)<0.00001,"keep the pivot fixed");
<<< "pivot after rotation",x,y >>>;

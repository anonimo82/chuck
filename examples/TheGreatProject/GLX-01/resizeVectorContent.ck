// GLX-01.05: scale content with the canvas.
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
check(image.resizeContent(128,96),"double the canvas and its content");
float affine[6];
check(image.getShapeTransform(0,affine) && affine[0]==2 && affine[3]==2,"measure the scale applied to the rectangle");
<<< "canvas width and horizontal scale",image.width(),affine[0] >>>;

// GLX-01.04: resize the canvas around existing geometry.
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
check(image.resizeCanvas(96,72),"enlarge the canvas");
float bounds[4];
check(image.getShapeGeometry(0,bounds) && bounds[2]==16 && bounds[3]==12,"keep the rectangle dimensions");
<<< "canvas width and rectangle width",image.width(),bounds[2] >>>;

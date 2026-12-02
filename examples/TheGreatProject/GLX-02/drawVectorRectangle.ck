// GLX-02.01: draw a rectangle.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addRect(8,8,16,12,0x356ac3,1.0),"draw a rectangle");
float geometry[4];
check(image.getShapeGeometry(0,geometry),"read rectangle geometry");
<<< "width and height",geometry[2],geometry[3] >>>;

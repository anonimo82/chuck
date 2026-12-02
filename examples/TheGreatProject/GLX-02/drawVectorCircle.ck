// GLX-02.03: draw a circle.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addCircle(24,20,10,0x356ac3,1.0),"draw a circle");
float geometry[3];
check(image.getShapeGeometry(0,geometry),"read circle geometry");
<<< "center and radius",geometry[0],geometry[1],geometry[2] >>>;

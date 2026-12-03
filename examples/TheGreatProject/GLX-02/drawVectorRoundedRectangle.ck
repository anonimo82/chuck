// GLX-02.02: draw a rounded rectangle.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addRoundedRect(8,8,30,18,4,6,0x356ac3,1.0),"draw a rounded rectangle");
float geometry[6];
check(image.getPrimitive(0,geometry),"read corner radii");
<<< "horizontal and vertical corner radii",geometry[4],geometry[5] >>>;

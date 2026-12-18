// GLX-02.04: draw an ellipse.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addEllipse(24,20,14,7,0x356ac3,1.0),"draw an ellipse");
float geometry[4];
check(image.getPrimitive(0,geometry),"read ellipse parameters");
<<< "horizontal and vertical radii",geometry[2],geometry[3] >>>;

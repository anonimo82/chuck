// GLX-02.07: change the inner and outer radii of a star.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addRadialPolygon(24,20,12,5,5,0,0x356ac3,1.0),"change the inner and outer radii of a star");
float geometry[6];
check(image.getPrimitive(0,geometry),"read existing radii");
16.0=>geometry[2];
7.0=>geometry[3];
check(image.setPrimitive(0,geometry) && image.getPrimitive(0,geometry),"update both radii");
<<< "outer and inner radii",geometry[2],geometry[3] >>>;

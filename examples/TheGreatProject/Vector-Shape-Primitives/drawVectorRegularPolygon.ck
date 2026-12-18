// GLX-02.05: draw a regular hexagon.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addRadialPolygon(24,20,12,12,6,0,0x356ac3,1.0),"draw a regular hexagon");
check(image.shapeGeometrySize(0)==12,"confirm six coordinate pairs");
<<< "hexagon vertices",image.shapeGeometrySize(0)/2 >>>;

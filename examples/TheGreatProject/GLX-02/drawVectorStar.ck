// GLX-02.06: draw a five-pointed star.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addRadialPolygon(24,20,12,5,5,0,0x356ac3,1.0),"draw a five-pointed star");
check(image.shapeGeometrySize(0)==20,"confirm alternating inner and outer vertices");
<<< "star outline vertices",image.shapeGeometrySize(0)/2 >>>;

// GLX-02.08: change the vertex count of a regular polygon.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addRadialPolygon(24,20,12,12,5,0,0x356ac3,1.0),"change the vertex count of a regular polygon");
float geometry[6];
check(image.getPrimitive(0,geometry),"read the pentagon parameters");
8.0=>geometry[4];
check(image.setPrimitive(0,geometry) && image.shapeGeometrySize(0)==16,"rebuild with eight vertices");
<<< "new vertex count",image.shapeGeometrySize(0)/2 >>>;

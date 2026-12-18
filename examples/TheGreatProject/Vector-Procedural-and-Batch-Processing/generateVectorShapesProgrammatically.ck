// GLX-29.01: create and position shapes from computed values.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");

for(0=>int i;i<4;i++) {
    check(image.addCircle(4+i*8,16,2+i*0.25,0x4488cc,1.0),"draw the next procedural circle");
}
check(image.shapes()==4,"produce four circles with code");
<<< "procedural shape count",image.shapes() >>>;

// GLX-03.04: add a cubic Bézier segment.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addPath("M 8 8 C 10 20 22 20 24 8",0x356ac3,1.0),"add a cubic Bézier segment");
check(image.pathSegments(0,0)==1,"read one cubic segment");
<<< "cubic with two control points",image.getPath(0) >>>;

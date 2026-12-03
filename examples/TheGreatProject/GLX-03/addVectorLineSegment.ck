// GLX-03.03: add a straight line segment.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addPath("M 8 8 L 24 20",0x356ac3,1.0),"add a straight line segment");
check(image.pathSegments(0,0)==1,"read one explicit segment");
<<< "line from (8, 8) to (24, 20)",image.getPath(0) >>>;

// GLX-03.02: draw a closed path.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addPath("M 8 8 L 24 8 L 24 20 Z",0x356ac3,1.0),"draw a closed path");
<<< "closed SVG commands",image.getPath(0) >>>;

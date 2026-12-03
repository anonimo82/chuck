// GLX-03.09: mirror handles at a symmetric node.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 0 0 C 2 0 6 0 8 0 C 8 4 14 4 16 0",0xc05030,1.0),"create the path");
check(image.applyPathNodeMode(0,0,1,2),"mirror the incoming handle");
check(image.getPath(0)=="M 0 0 C 2 0 6 0 8 0 C 10 0 14 4 16 0","compare the handle lengths");
<<< "SVG path",image.getPath(0) >>>;

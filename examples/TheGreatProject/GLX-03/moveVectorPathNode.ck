// GLX-03.05: move a Bézier node.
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
check(image.movePathNode(0,0,1,8,2),"move the middle node to (8, 2)");
<<< "SVG path",image.getPath(0) >>>;

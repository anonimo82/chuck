// GLX-03.10: remove the incoming tangent at a node.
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
check(image.removePathTangent(0,0,1,0),"collapse the incoming handle onto the node");
check(image.getPath(0)=="M 0 0 C 2 0 8 0 8 0 C 8 4 14 4 16 0","read the collapsed handle");
<<< "SVG path",image.getPath(0) >>>;

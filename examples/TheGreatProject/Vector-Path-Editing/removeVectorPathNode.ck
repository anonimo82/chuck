// GLX-04.02: remove an intermediate path node.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 0 0 L 4 4 L 16 0",0xc05030,1.0),"create the path");
check(image.removePathNode(0,0,1) && image.pathSegments(0,0)==1,"remove the intermediate node");
<<< "SVG path",image.getPath(0) >>>;

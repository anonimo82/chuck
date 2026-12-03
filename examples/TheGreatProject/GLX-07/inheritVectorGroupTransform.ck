// GLX-07.06: inherit a transformation from a parent group.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(4,4,24,24,0xc05030,1.0),"create a rectangle");
check(image.addCircle(26,26,2,0xffffff,1.0) && image.groupShapes(0,2)==0,"group two shapes");
check(image.setNodeLocalTransform([0],[1.0,0.0,0.0,1.0,6.0,8.0]),"translate the parent group");
float world[6];
check(image.getNodeWorldTransform([0,0],world) && world[4]==6 && world[5]==8,"read the inherited translation");
<<< "child world translation",world[4],world[5] >>>;

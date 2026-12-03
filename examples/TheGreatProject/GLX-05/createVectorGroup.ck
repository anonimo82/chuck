// GLX-05.01: create a group from two objects.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(2,2,12,12,0xc05030,1.0) &&
      image.addCircle(10,10,5,0x4050c0,1.0),"create two overlapping shapes");
check(image.groupShapes(0,2)==0,"group the first two shapes");
check(image.nodeType([0])=="g","inspect the resulting group");
<<< "children in the group",image.groupSize(0) >>>;

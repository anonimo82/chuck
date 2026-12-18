// GLX-05.07: move a top-level shape into a group.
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
check(image.addCircle(24,16,3,0x60b030,1.0),"add a third shape");
check(image.groupShapes(0,2)==0,"group the first two shapes");
check(image.transferNode([1],[0],2,0) && image.groupSize(0)==3,"move the third shape into the group");
<<< "top-level objects and group children",image.shapes(),image.groupSize(0) >>>;

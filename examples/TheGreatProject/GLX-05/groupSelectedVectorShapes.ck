// GLX-05.03: group a contiguous range in the stack.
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
check(image.groupShapes(1,2)==1 && image.nodeType([0])=="rect","group only the last two objects");
<<< "ungrouped first object and group size",image.nodeType([0]),image.groupSize(1) >>>;

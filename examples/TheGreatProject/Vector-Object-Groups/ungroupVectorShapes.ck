// GLX-05.04: restore children to the top-level stack.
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
check(image.ungroupShape(0)==2 && image.nodeType([1])=="circle","restore both children in order");
<<< "restored shapes",image.nodeType([0]),image.nodeType([1]) >>>;

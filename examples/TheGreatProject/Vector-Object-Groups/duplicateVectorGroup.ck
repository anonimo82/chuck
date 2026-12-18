// GLX-05.06: duplicate a subtree.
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
check(image.duplicateShape(0)==1 && image.groupSize(1)==2,"duplicate both children");
<<< "original and duplicate group sizes",image.groupSize(0),image.groupSize(1) >>>;

// GIM-07.02: duplicate a vector path before changing its geometry.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage pathImage;
check(pathImage.create(8,8),"create the path canvas");
check(pathImage.addPath("M 1 1 L 7 1 L 7 7 L 1 7 Z",0xc05030,1.0),"create the path geometry");

check(pathImage.duplicateShape(0)==1 &&
      pathImage.movePathNode(1,0,1,6,2),"move a vertex on the copy");
check(pathImage.getPath(0)!=pathImage.getPath(1),"keep the original geometry independent");
<<< "original and duplicate paths",pathImage.getPath(0),pathImage.getPath(1) >>>;

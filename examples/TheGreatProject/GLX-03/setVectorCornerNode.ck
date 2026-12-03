// GLX-03.07: keep independent handles at a corner.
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
check(image.setPathNodeMode(0,0,1,0) &&
      image.setPathTangent(0,0,1,1,10,5),"set corner mode and move just the outgoing handle");
check(image.getPath(0)=="M 0 0 C 2 0 6 0 8 0 C 10 5 14 4 16 0","keep the incoming handle unchanged");
<<< "SVG path",image.getPath(0) >>>;

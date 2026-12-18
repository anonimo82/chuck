// GLX-09.09: animate stroke color and alpha.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addLine(6,16,24,16,2,0xc05030,1.0),"create a horizontal line");
int pixels[4096];
check(image.setShapeStroke(0,0x002040,1.0,2) &&
      image.setNodeCurve([0],10,me.dir()+"../data/vector-color-rise.curve") &&
      image.setNodeCurve([0],13,me.dir()+"../data/vector-unit-rise.curve"),"animate stroke red and alpha");
check(image.exportPixelsAt(32,32,1.0,pixels),"sample the midpoint");
check(pixels[(16*32+16)*4]>=126 && pixels[(16*32+16)*4]<=130 && pixels[(16*32+16)*4+3]>=127 && pixels[(16*32+16)*4+3]<=128,"observe both paint changes");
<<< "red and alpha halfway through",pixels[(16*32+16)*4],pixels[(16*32+16)*4+3] >>>;

// GLX-14.08: animate red and blue paint channels independently.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(1,1,4,4,0xc05030,1.0),"create the source rectangle");
int pixels[4096];

check(image.setShapeFill(0,0x000020,1.0) &&
      image.setNodeCurve([0],6,me.dir()+"../data/vector-color-rise.curve") &&
      image.setNodeCurve([0],8,me.dir()+"../data/vector-color-rise.curve"),"animate red and blue together");
check(image.exportPixelsAt(32,32,1.0,pixels),"sample RGBA pixels");
check(pixels[(2*32+2)*4+0]==128 && pixels[(2*32+2)*4+2]==128,"sample both color channels");
<<< "red and blue channels at one second",pixels[(2*32+2)*4+0],pixels[(2*32+2)*4+2] >>>;

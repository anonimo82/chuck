// GLX-08.06: animate one RGB channel of the fill.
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
int pixels[4096];
check(image.setShapeFill(0,0x002040,1.0) &&
      image.setNodeCurve([0],6,me.dir()+"../data/vector-color-rise.curve"),"animate the red channel from 0 to 255");
check(image.exportPixelsAt(32,32,1.0,pixels),"sample the midpoint");
check(pixels[(16*32+16)*4]>=127 && pixels[(16*32+16)*4]<=128,"read the interpolated red channel");
<<< "red halfway through the curve",pixels[(16*32+16)*4] >>>;

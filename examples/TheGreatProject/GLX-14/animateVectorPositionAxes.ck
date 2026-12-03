// GLX-14.07: sample horizontal and vertical curves together.
@import "VectorIO";
@import "KeyframeIO";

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

KeyframeCurve x,y;
check(x.add(0.0,0.0,"linear") && x.add(2.0,20.0,"linear") &&
      y.add(0.0,0.0,"linear") && y.add(2.0,8.0,"linear"),"create one curve per coordinate");
KeyframeMultiCurve position;
float xy[2];
check(position.configure(2) && position.setChannel(0,x) && position.setChannel(1,y) &&
      position.sample(1.0,xy),"sample both coordinates at the same time");
check(image.translateShape(0,xy[0],xy[1]),"apply the animated position");
check(image.exportPixelsAt(32,32,1.0,pixels),"sample RGBA pixels");
check(pixels[(6*32+12)*4+3]==255,"locate the shape at the sampled position");
<<< "sampled X and Y offset",xy[0],xy[1] >>>;

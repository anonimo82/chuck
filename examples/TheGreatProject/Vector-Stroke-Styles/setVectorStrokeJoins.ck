// GLX-09.06: select miter, round, or bevel joins.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 6 24 L 16 6 L 26 24",0xc05030,1.0) &&
      image.setShapeFill(0,-1,0.0),"create a path with a sharp corner");
check(image.setShapeStroke(0,0xc05030,1.0,6),"update the line paint");

int pixels[4096];
for(0=>int joinStyle;joinStyle<3;joinStyle++) {
    check(image.setAdvancedPaint(0,0,0,joinStyle,4),"select the join style");
    check(image.exportPixels(32,32,pixels),"render the join");
    <<< "join code and alpha above the corner",joinStyle,pixels[(2*32+16)*4+3] >>>;
}

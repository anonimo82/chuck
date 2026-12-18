// GLX-09.05: select butt, round, or square caps.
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
for(0=>int cap;cap<3;cap++) {
    check(image.setAdvancedPaint(0,0,cap,0,4),"select the cap style");
    check(image.exportPixels(32,32,pixels),"render the capped line");
    <<< "cap code and alpha just before the endpoint",cap,pixels[(16*32+5)*4+3] >>>;
}

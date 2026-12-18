// GLX-10.04: move the focus independently of the radial center.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(0,0,32,32,0xc05030,1.0),"create a rectangle");
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
check(image.setGradient(0,0,1,[0.5,0.5,0.5],stops),"apply a centered radial fill");
check(image.setGradientFocus(0,0,[0.25,0.5]),"move the focus to one quarter of the width");
float focus[2];
check(image.getGradientFocus(0,0,focus) && focus[0]==0.25 && focus[1]==0.5,"read the adjusted focus");
<<< "normalized focus",focus[0],focus[1] >>>;

// GLX-25.01: render a single vector frame to PNG.
// Arguments: unused PNG output path.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(0,0,8,8,0xff0000,1.0),"draw a red square");
check(me.args()==1,"supply an unused PNG output path");
check(image.render(me.arg(0),32,32),"render the still frame");
<<< "rendered PNG",me.arg(0) >>>;

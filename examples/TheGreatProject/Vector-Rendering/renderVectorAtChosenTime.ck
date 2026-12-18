// GLX-25.02: render a PNG at a chosen animation time.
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
check(image.setNodeCurve([0],0,me.dir()+"../data/vector-motion.curve"),"animate horizontal translation");
check(me.args()==1,"supply an unused PNG output path");
check(image.renderAt(me.arg(0),32,32,0.75),"render at 0.75 seconds");
<<< "rendered timed PNG",me.arg(0) >>>;

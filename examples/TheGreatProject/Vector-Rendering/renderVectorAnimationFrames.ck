// GLX-25.03: render an animation as a series of PNGs.
// Arguments: unused output prefix for numbered PNGs.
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

check(me.args()==1,"supply an unused output prefix");
check(image.renderSequence(me.arg(0),32,32,0.0,1.0,3)==3,"render three timed frames");
<<< "three PNG frames written with prefix",me.arg(0) >>>;

// GLX-26.03: export Lottie Animation.
// Arguments: new.json.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the output argument listed in the header");
me.arg(0) => string output;

VectorImage image;
check(image.create(32,32) && image.addRect(1,1,8,8,0xff0000,1.0), "create vector rectangle");
check(image.setNodeCurve([0],0,me.dir()+"../data/vector-motion.curve"), "attach horizontal motion");

check(image.exportLottie(output,60.0,2.0), "export vector example");
<<< "output", output >>>;

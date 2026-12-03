// GLX-27.03: report Vector Export Diagnostic.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32) && image.addRect(1,1,8,8,0xff0000,1.0), "create vector rectangle");
check(image.setNodeCurve([0],0,me.dir()+"../data/vector-motion.curve"), "attach horizontal motion");

image.exportDiagnostic("lottie",60.0,0.0) => string reason;
check(reason=="unsupported-content-or-timing", "identify invalid duration");
<<< "export diagnostic", reason >>>;

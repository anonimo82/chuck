// GLX-27.02: check Vector Format Restrictions.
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

check(image.checkExport("lottie",60.0,2.0) && !image.checkExport("tgs",60.0,2.0), "different canvas restrictions");
<<< "32 x 32 supports Lottie; TGS requires 512 x 512" >>>;

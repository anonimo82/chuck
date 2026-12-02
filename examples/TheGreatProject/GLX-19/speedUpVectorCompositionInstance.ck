// GLX-19.02: play the composition at double speed.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
int rootPath[0];
check(image.addRect(1,1,6,6,0xff0000,1.0),"create a red source rectangle");
check(image.setNodeCurve([0],0,me.dir()+"../data/vector-motion.curve"),"animate source translation");
check(image.createComposition([0])==0 && image.addCompositionInstance(0,rootPath,1) &&
      image.editNode([0],0,0),"retain an instance of the animated source");
check(image.setNodeTime([0],1,0.0,2.0,2.0),"run local composition time twice as fast");
int pixels[4096];
check(image.exportPixelsAt(32,32,0.25,pixels),"sample RGBA pixels");
check(pixels[(3*32+11)*4+3]==255 && pixels[(3*32+6)*4+3]==0,"at global 0.25 seconds sample the local 0.5-second position");
<<< "alpha at the double-speed position",pixels[(3*32+11)*4+3] >>>;

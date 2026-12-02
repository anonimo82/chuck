// GLX-19.06: repeat a short instance at spaced start times.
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
image.createComposition([0])=>int resource;
check(resource==0,"snapshot the source shape");
check(image.addCompositionInstance(resource,rootPath,1),"add a shared instance");
check(image.editNode([0],0,0),"remove the source shape while retaining its composition");
int pixels[4096];
check(image.setNodeTime([0],1,0.0,1.0,0.5) && image.repeatTimedInstance([0],2,1.0)==2,
      "schedule two one-second-spaced repeats");
check(image.exportPixelsAt(32,32,0.75,pixels),"sample RGBA pixels");
check(pixels[(3*32+3)*4+3]==0,"render a gap between instances");
check(image.exportPixelsAt(32,32,1.25,pixels),"sample RGBA pixels");
check(pixels[(3*32+3)*4+3]==255,"render during the first repeat");
check(image.exportPixelsAt(32,32,2.25,pixels),"sample RGBA pixels");
check(pixels[(3*32+3)*4+3]==255,"render during the second repeat");
<<< "total timed instances",image.shapes() >>>;

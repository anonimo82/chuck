// GLX-19.03: limit a composition instance to a half-open interval.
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
check(image.setNodeTime([0],1,0.0,1.0,1.0),"limit the instance to one local second");
check(image.exportPixelsAt(32,32,0.5,pixels),"sample RGBA pixels");
check(pixels[(3*32+3)*4+3]==255,"render before the duration expires");
check(image.exportPixelsAt(32,32,1.0,pixels),"sample RGBA pixels");
check(pixels[(3*32+3)*4+3]==0,"hide the instance exactly at its end");
<<< "alpha on the end boundary",pixels[(3*32+3)*4+3] >>>;

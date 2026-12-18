// GLX-18.07: transform each composition instance separately.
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
check(image.addCompositionInstance(resource,rootPath,2) &&
      image.transformNode([1],[1.0,0.0,0.0,1.0,10.0,0.0]) && image.transformNode([2],[1.0,0.0,0.0,1.0,0.0,10.0]),"offset one copy horizontally and the other vertically");
int pixels[4096];
check(image.exportPixelsAt(32,32,0.0,pixels),"sample RGBA pixels");
check(pixels[(3*32+13)*4+3]==255 && pixels[(13*32+3)*4+3]==255 && pixels[(13*32+13)*4+3]==0,"sample both independently transformed positions");
<<< "alpha at the two instance positions",pixels[(3*32+13)*4+3],pixels[(13*32+3)*4+3] >>>;

// GLX-18.03: reuse a composition inside another composition.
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
check(image.transformNode([1],[1.0,0.0,0.0,1.0,12.0,0.0]) && image.createComposition([1])==1,"snapshot a translated instance");
check(image.addCompositionInstance(1,rootPath,2) && image.editNode([1],0,0),"keep only the enclosing instance");
int pixels[4096];
check(image.exportPixelsAt(32,32,0.0,pixels),"sample RGBA pixels");
check(pixels[(3*32+15)*4+3]==255,"render the nested instance at its translated position");
<<< "number of composition resources",image.compositionCount() >>>;

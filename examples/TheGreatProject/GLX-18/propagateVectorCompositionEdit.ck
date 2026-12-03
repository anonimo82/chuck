// GLX-18.06: update the shared resource for all instances.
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
      image.transformNode([1],[1.0,0.0,0.0,1.0,10.0,0.0]) && image.transformNode([2],[1.0,0.0,0.0,1.0,20.0,0.0]),"place two copies apart");
check(image.setShapeFill(0,0x0000ff,1.0) && image.updateComposition(resource,[0]),"publish new blue paint from the source");
int pixels[4096];
check(image.exportPixelsAt(32,32,0.0,pixels),"sample RGBA pixels");
check(pixels[(3*32+13)*4+2]==255 && pixels[(3*32+23)*4+2]==255,"observe the update in both copies");
<<< "blue channel in both instances",pixels[(3*32+13)*4+2],pixels[(3*32+23)*4+2] >>>;

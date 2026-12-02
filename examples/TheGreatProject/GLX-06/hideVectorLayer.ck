// GLX-06.05: hide a layer and inspect transparency.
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
check(image.createLayer(rootPath,0),"create a top-level layer");
check(image.addRect(0,0,16,16,0xc05030,1.0) &&
      image.transferNode([1],[0],0,0),"put the rectangle in the layer");
int pixels[4096];
check(image.changeLayer([0],2) && image.exportPixels(32,32,pixels) &&
      pixels[(8*32+8)*4+3]==0,"hide the rectangle");
<<< "alpha inside the hidden rectangle",pixels[(8*32+8)*4+3] >>>;

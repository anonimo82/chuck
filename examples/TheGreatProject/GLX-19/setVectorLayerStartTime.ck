// GLX-19.04: set the first visible instant of a layer.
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
check(image.createLayer(rootPath,0),"create a layer");
check(image.addRect(1,1,6,6,0xff0000,1.0),"create a red source rectangle");
check(image.transferNode([1],[0],0,0),"parent the rectangle to the layer");
int pixels[4096];
check(image.setNodeTime([0],0,1.0,3.0,0.0),"start the layer at one second");
check(image.exportPixelsAt(32,32,0.99,pixels),"sample RGBA pixels");
check(pixels[(3*32+3)*4+3]==0,"hide the layer before its start");
check(image.exportPixelsAt(32,32,1.0,pixels),"sample RGBA pixels");
check(pixels[(3*32+3)*4+3]==255,"render at the start boundary");
<<< "layer alpha at its start",pixels[(3*32+3)*4+3] >>>;

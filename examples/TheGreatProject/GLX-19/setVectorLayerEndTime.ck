// GLX-19.05: set the exclusive end of the visible span of a layer.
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
check(image.setNodeTime([0],0,0.0,2.0,0.0),"end the layer at two seconds");
check(image.exportPixelsAt(32,32,1.99,pixels),"sample RGBA pixels");
check(pixels[(3*32+3)*4+3]==255,"render just before the end");
check(image.exportPixelsAt(32,32,2.0,pixels),"sample RGBA pixels");
check(pixels[(3*32+3)*4+3]==0,"hide the layer at the end boundary");
<<< "layer alpha at its end",pixels[(3*32+3)*4+3] >>>;

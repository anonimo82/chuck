// GLX-06.07: limit the layer to a time interval.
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
check(image.setNodeTime([0],0,1.0,3.0,0.0),"set the visible interval in seconds");
check(image.exportPixelsAt(32,32,0.0,pixels) && pixels[(8*32+8)*4+3]==0,"sample before the interval");
check(image.exportPixelsAt(32,32,2.0,pixels) && pixels[(8*32+8)*4+3]==255,"sample inside the interval");
<<< "layer alpha at two seconds",pixels[(8*32+8)*4+3] >>>;

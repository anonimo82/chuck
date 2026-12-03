// GLX-23.03: detach one fill from a shared paint resource.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(0,0,8,8,0xff0000,1.0) &&
      image.addRect(16,0,8,8,0x0000ff,1.0),"add two reference shapes");
image.createSharedColor(0x00ff00,1.0)=>int paintId;
check(paintId>=0,"register a green paint resource");
check(image.linkPaint(0,0,paintId) && image.linkPaint(1,0,paintId),"link the two fills to the same resource");
check(image.unlinkColor(0,0) && image.paintResource(0,0)==-1,"detach the first fill");
check(image.updateSharedColor(paintId,0xff0000,1.0),"change the shared resource to red");
int pixels[4096];
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(4*32+4)*4+0]==0 && pixels[(4*32+20)*4+0]==255,"sample both fills after the shared update");
<<< "red channel in both shapes",pixels[(4*32+4)*4+0],pixels[(4*32+20)*4+0] >>>;

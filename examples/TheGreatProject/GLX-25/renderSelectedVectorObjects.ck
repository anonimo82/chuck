// GLX-25.05: render only a selected subset.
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
int pixels[4096];

check(image.exportSelectionPixelsAt(32,32,0.0,[1],pixels),"render only the second rectangle");
check(pixels[(4*32+4)*4+3]==0 && pixels[(4*32+20)*4+2]==255,"exclude the first rectangle");
<<< "alpha at the unselected and selected locations",pixels[(4*32+4)*4+3],pixels[(4*32+20)*4+3] >>>;

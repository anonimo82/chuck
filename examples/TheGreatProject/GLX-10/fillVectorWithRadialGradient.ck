// GLX-10.02: paint a radial gradient.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(0,0,32,32,0xc05030,1.0),"create a rectangle");
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
check(image.setGradient(0,0,1,[0.5,0.5,0.5],stops),"apply a centered radial fill");
int pixels[4096];
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(16*32+16)*4]>pixels[(16*32+16)*4+2] && pixels[(0*32+0)*4]<pixels[(0*32+0)*4+2],"sample color near the center and corner");
<<< "center red and corner blue",pixels[(16*32+16)*4],pixels[(0*32+0)*4+2] >>>;

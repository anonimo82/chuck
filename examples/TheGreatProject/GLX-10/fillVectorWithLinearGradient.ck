// GLX-10.01: paint a horizontal linear gradient.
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
[0.0,0.0,1.0,0.0] @=> float axis[];
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
check(image.setGradient(0,0,0,axis,stops),"apply a linear red-to-blue fill");
int pixels[4096];
check(image.exportPixels(32,32,pixels),"render RGBA pixels");
check(pixels[(16*32+2)*4]>pixels[(16*32+2)*4+2] && pixels[(16*32+29)*4]<pixels[(16*32+29)*4+2],"sample color near both ends");
<<< "red at the left and blue at the right",pixels[(16*32+2)*4],pixels[(16*32+29)*4+2] >>>;

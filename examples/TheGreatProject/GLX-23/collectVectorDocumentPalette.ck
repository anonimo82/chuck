// GLX-23.05: collect the unique colors from document paint.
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
int colors[2];
check(image.paletteSize()==2 && image.getPalette(colors),"extract both colors");
<<< "document palette",colors[0],colors[1] >>>;

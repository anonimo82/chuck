// GLX-23.07: export the document palette.
// Arguments: unused output path ending in .gpl.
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
check(me.args()==1,"supply an unused output path ending in .gpl");
check(image.exportPalette(me.arg(0)),"export two colors");
VectorImage reopened;
check(reopened.create(8,8) && reopened.importPalette(me.arg(0))==2,"read the two colors back");
<<< "exported palette size",reopened.paletteSize() >>>;

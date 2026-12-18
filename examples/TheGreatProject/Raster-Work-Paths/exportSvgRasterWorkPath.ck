// GIM-07.16: save an editable raster work path as SVG.
// Arguments: unused output path ending in .svg.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage pathImage;
check(pathImage.create(8,8),"create the path canvas");
check(pathImage.addPath("M 1 1 L 7 1 L 7 7 L 1 7 Z",0xc05030,1.0),"create the path geometry");

check(me.args()==1,"supply an unused output path ending in .svg");
check(pathImage.save(me.arg(0)),"save the SVG");
VectorImage reopened;
check(reopened.loadEditable(me.arg(0)) &&
      reopened.getPath(0)==pathImage.getPath(0),"recover the same path commands from the SVG");
<<< "reopened SVG path",reopened.getPath(0) >>>;

// GLX-04.05: detach a rounded rectangle from its primitive parameters.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRoundedRect(2,2,20,12,3,3,0xc05030,1.0),"create a parametric rounded rectangle");
image.getPath(0)=>string outline;
check(image.primitiveToPath(0) && image.primitiveKind(0)==-1 && image.getPath(0)==outline,
      "preserve the outline while detaching its parameters");
<<< "SVG path",image.getPath(0) >>>;

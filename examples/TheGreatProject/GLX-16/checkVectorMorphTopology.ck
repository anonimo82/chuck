// GLX-16.04: check that cubic segments match before morphing.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addPath("M 0 0 L 8 8",0xc05030,1.0),"create the path");
check(image.addPath("M 0 0 C 0 8 8 0 8 8",0xc05030,1.0),"create the path");
check(image.addPath("M 2 2 C 2 8 10 2 10 10",0xc05030,1.0),"create the path");

check(!image.pathsCompatible(0,1) && image.pathsCompatible(1,2),"compare line and cubic topology");
<<< "line versus cubic, then cubic versus cubic",image.pathsCompatible(0,1),image.pathsCompatible(1,2) >>>;

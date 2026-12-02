// GIM-07.04: join two same-style paths into a compound path.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage pathImage;
check(pathImage.create(8,8),"create the path canvas");
check(pathImage.addPath("M 1 1 L 3 1 L 3 3 Z",0xc05030,1.0),"create the path geometry");
check(pathImage.addPath("M 5 5 L 7 5 L 7 7 Z",0xc05030,1.0),"create the path geometry");

check(pathImage.joinPaths(0,1) && pathImage.shapes()==1 &&
      pathImage.pathSubpaths(0)==2,"combine both subpaths under one path");
<<< "SVG path",pathImage.getPath(0) >>>;

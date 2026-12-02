// GLX-03.01: draw an open path.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.addPath("M 8 8 L 24 8 L 24 20",0x356ac3,1.0),"draw an open path");
check(image.setShapeStroke(0,0x356ac3,1.0,2.0) &&
      image.setShapeFill(0,-1,0.0),"stroke the open path");
<<< "open SVG commands",image.getPath(0) >>>;

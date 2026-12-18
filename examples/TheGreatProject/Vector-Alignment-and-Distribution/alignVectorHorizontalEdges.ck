// GLX-24.03: align horizontal edges and centers.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(2,3,4,4,0xff0000,1.0) &&
      image.addRect(8,11,6,6,0x00ff00,1.0) &&
      image.addRect(20,20,4,4,0x0000ff,1.0),"create three differently positioned rectangles");
float bounds[4];

for(0=>int mode;mode<3;mode++) {
    check(image.alignNodes([0,1,2],0,mode,0) && image.getNodeBounds([0],bounds),"align the selection to the canvas");
    [0,14,28] @=> int coordinates[];
    check(Math.fabs(bounds[0]-coordinates[mode])<0.01,"verify the chosen alignment");
    <<< "alignment mode and bound",mode,bounds[0] >>>;
}

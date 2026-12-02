// GLX-24.01: align right edges against the canvas.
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
check(image.alignNodes([0,1,2],0,2,0) && image.getNodeBounds([0],bounds),"position the objects and measure a bound");
check(Math.fabs(bounds[0]-28)<0.01,"check the aligned bound");
<<< "measured coordinate",bounds[0] >>>;

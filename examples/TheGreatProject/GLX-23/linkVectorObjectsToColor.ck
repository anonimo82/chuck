// GLX-23.02: attach a single paint resource to two fills.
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
image.createSharedColor(0x00ff00,1.0)=>int paintId;
check(paintId>=0,"register a green paint resource");
check(image.linkPaint(0,0,paintId) && image.linkPaint(1,0,paintId),"link the two fills to the same resource");
check(image.paintResource(0,0)==paintId && image.paintResource(1,0)==paintId,"confirm both paint links");
<<< "shared fill resource IDs",image.paintResource(0,0),image.paintResource(1,0) >>>;

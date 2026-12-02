// GLX-23.08: link two fills to one gradient.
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

check(image.setGradient(0,0,0,[0.0,0.0,1.0,0.0],[0.0,16711680.0,1.0,1.0,255.0,1.0]),"create a gradient fill");
image.paintResource(0,0)=>int paintId;
check(paintId>=0 && image.linkPaint(1,0,paintId),"share that gradient with a second shape");
check(image.updateSharedGradientGeometry(paintId,[0.0,0.0,0.0,1.0]),"turn the shared gradient vertical");
float axis[4];
check(image.getGradientData(1,0,0,axis) && axis[2]==0 && axis[3]==1,"observe the update in the linked shape");
<<< "linked gradient endpoint",axis[2],axis[3] >>>;

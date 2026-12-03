// GLX-10.10: assign gradients to fill and stroke independently.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(4,4,24,24,0xc05030,1.0) &&
      image.setShapeStroke(0,0xffffff,1.0,3),"create a shape with fill and stroke");
[0.0,0.0,1.0,0.0] @=> float axis[];
[0.0,16711680.0,1.0,1.0,255.0,1.0] @=> float stops[];
check(image.setGradient(0,0,0,axis,stops),"apply a linear red-to-blue fill");
check(image.setGradient(0,1,1,[0.5,0.5,0.5],stops),"apply a radial gradient to the stroke");
check(image.gradientKind(0,0)==0 && image.gradientKind(0,1)==1,"read each paint target independently");
<<< "gradient kind for fill and stroke",image.gradientKind(0,0),image.gradientKind(0,1) >>>;

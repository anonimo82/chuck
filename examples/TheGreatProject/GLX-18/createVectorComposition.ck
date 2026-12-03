// GLX-18.01: snapshot a vector shape as a reusable composition.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addRect(1,1,6,6,0xff0000,1.0),"create a red source rectangle");
image.createComposition([0])=>int resource;
check(resource==0 && image.compositionCount()==1,"create a reusable resource from the rectangle");
<<< "composition ID",resource >>>;

// GLX-20.04: change the size of a text object.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addText("Hi","Sans",16.0,400,0,2.0,2.0,0xc05030,1.0),"create an editable text object");
float typography[5];
check(image.editText(0,"Hi","Sans",22.0,400,0) &&
      image.getTextTypography(0,typography) && typography[0]==22,"set the text size to 22");
<<< "text size",typography[0] >>>;

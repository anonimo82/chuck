// GLX-20.05: apply bold italic typography to a text object.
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
check(image.editText(0,"Hi","Sans",16.0,700,1) &&
      image.getTextTypography(0,typography) && typography[1]==700 && typography[2]==1,"apply bold italic style");
<<< "font weight and italic flag",typography[1],typography[2] >>>;

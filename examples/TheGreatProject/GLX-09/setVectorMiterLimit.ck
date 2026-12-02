// GLX-09.07: cap the length of sharp miter joins.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
check(image.addLine(6,16,24,16,2,0xc05030,1.0),"create a horizontal line");
check(image.setAdvancedPaint(0,0,0,0,2.5),"set a miter limit of 2.5 widths");
float paint[4];
check(image.getAdvancedPaint(0,paint),"read the stroke options");
check(paint[3]==2.5,"retrieve the requested limit");
<<< "miter limit",paint[3] >>>;

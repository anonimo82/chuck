// GLX-20.03: choose a font family for vector text.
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
check(image.editText(0,"Hi","Serif",16.0,400,0) && image.textFont(0)=="Serif","record the Serif family");
<<< "selected font family",image.textFont(0) >>>;

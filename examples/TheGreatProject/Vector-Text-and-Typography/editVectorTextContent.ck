// GLX-20.02: replace the wording of a text object.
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
check(image.editText(0,"Go","Sans",16.0,400,0) && image.getText(0)=="Go","replace the text");
<<< "updated content",image.getText(0) >>>;

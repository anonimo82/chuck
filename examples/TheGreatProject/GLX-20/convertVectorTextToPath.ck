// GLX-20.07: turn generated text outlines into ordinary vector geometry.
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
check(image.textToPath(0) && image.shapeType(0)=="path" && image.getText(0)=="","detach the text from its glyph outlines");
<<< "converted shape type",image.shapeType(0) >>>;

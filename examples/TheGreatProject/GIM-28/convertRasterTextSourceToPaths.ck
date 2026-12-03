// GIM-28.13: turn editable text into vector glyph outlines.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


VectorImage textImage;
check(textImage.create(96,48) &&
      textImage.addText("Path","Sans",20,400,0,4,4,0x2040a0,1.0),"create the text source");
check(textImage.textToPath(0) && textImage.shapeType(0)=="path" &&
      textImage.getText(0)=="","detach the glyph outline from the text");
<<< "type of the converted object",textImage.shapeType(0) >>>;

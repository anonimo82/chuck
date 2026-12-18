// GIM-07.15: load an editable SVG with a path.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage pathImage;
check(pathImage.loadEditable(me.dir()+"../data/vector-face.svg") &&
      pathImage.shapeType(3)=="path","load a local SVG and find the face outline detail");
<<< "imported path",pathImage.getPath(3) >>>;

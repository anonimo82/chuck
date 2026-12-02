// GLX-01.01: create an editable vector document.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(64,48),"create a 64 by 48 canvas");
check(image.loaded() && image.shapes()==0,"start with an empty document");
<<< "editable shapes",image.shapes() >>>;

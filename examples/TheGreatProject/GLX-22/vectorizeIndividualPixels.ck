// GLX-22.04: convert visible pixel runs to editable rectangles.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
[250,4,8,255,250,4,8,255,0,32,240,255,15,200,30,0] @=> int source[];
check(image.importPixels(2,2,source),"convert visible pixels to rectangles");
check(image.shapes()==2 && image.shapeType(0)=="rect","merge the adjacent identical red pixels");
<<< "rectangles in the vectorized image",image.shapes() >>>;

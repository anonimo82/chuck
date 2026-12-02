// GLX-23.06: import a local palette as shared paint.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage image;
check(image.create(32,32),"create the canvas");
me.dir()+"../data/vector-swatches.gpl"=>string source;
check(image.importPalette(source)==2 && image.paletteSize()==2,"import two palette entries");
<<< "imported palette size",image.paletteSize() >>>;

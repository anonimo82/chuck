// BLD-18.03: retrieve the Bézier outline of a shaped glyph.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage glyph;
check(glyph.create(64,64) && glyph.addText("O","Sans",40,400,0,4,2,0xffffff,1),"shape a glyph with an interior counter");
check(glyph.textToPath(0),"convert the glyph into vector curves");
check(glyph.getText(0)=="" && glyph.getPath(0).length()>0,"verify the geometry");
<<< "result",glyph.pathSubpaths(0),glyph.getPath(0).length() >>>;

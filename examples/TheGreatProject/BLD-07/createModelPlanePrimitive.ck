// BLD-07.07: create a rectangular plane with two triangles.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

PlaneGeometry primitive;
primitive.positions() @=> vec3 vertices[];
primitive.indices() @=> int indices[];
check(vertices.size()==4 && indices.size()==6,"verify the result");
<<< "result",vertices.size(),indices.size()/3 >>>;

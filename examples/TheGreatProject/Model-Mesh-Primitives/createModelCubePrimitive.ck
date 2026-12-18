// BLD-07.01: create indexed cube geometry.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

CubeGeometry primitive;
primitive.positions() @=> vec3 vertices[];
primitive.indices() @=> int indices[];
check(indices.size()==36,"verify the result");
<<< "result",vertices.size(),indices.size()/3 >>>;

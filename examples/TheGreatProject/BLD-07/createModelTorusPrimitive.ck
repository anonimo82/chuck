// BLD-07.06: create an indexed torus.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TorusGeometry primitive;
primitive.positions() @=> vec3 vertices[];
primitive.indices() @=> int indices[];
check(vertices.size()>20 && indices.size()>60,"verify the result");
<<< "result",vertices.size(),indices.size()/3 >>>;

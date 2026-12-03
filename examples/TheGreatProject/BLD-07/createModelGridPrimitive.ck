// BLD-07.08: create a subdivided grid plane.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

PlaneGeometry primitive(2.0,1.0,3,2);
primitive.positions() @=> vec3 vertices[];
primitive.indices() @=> int indices[];
check(vertices.size()==12 && indices.size()==36,"verify the result");
<<< "result",vertices.size(),indices.size()/3 >>>;

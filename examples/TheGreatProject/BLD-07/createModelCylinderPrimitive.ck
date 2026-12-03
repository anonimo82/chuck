// BLD-07.04: create a cylinder with a finite top and bottom radius.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

CylinderGeometry primitive;
primitive.positions() @=> vec3 vertices[];
primitive.indices() @=> int indices[];
check(primitive.radiusTop()>0 && primitive.radiusBottom()>0 && indices.size()>0,"verify the result");
<<< "result",vertices.size(),indices.size()/3 >>>;

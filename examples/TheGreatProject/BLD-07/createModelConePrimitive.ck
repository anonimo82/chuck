// BLD-07.05: create a cone by giving the cylinder a zero top radius.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

CylinderGeometry primitive(0.0,1.0,2.0,12,1,0,0.0,2*pi);
primitive.positions() @=> vec3 vertices[];
primitive.indices() @=> int indices[];
check(primitive.radiusTop()==0 && primitive.radiusBottom()==1 && indices.size()>0,"verify the result");
<<< "result",vertices.size(),indices.size()/3 >>>;

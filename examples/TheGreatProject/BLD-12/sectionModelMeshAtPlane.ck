// BLD-12.03: query the geometric section without editing either triangle.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0] @=> float vertices[];
check(mesh.createMesh(vertices,[0,1,2,0,2,3]),"create a square from two triangles");
float segments[12];
check(mesh.sectionPlane(0,@(1,0,0),@(1,0,0),segments)==2,"sample both cut segments");
check(segments[0]==1 && segments[3]==1 && segments[6]==1 && mesh.faces(0)==2,"verify the geometry");
<<< "mesh result",segments[0],segments[1],segments[4] >>>;

// BLD-10.01: split each triangle into four using shared midpoints.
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
check(mesh.subdivideMesh(0),"apply the topology edit");
check(mesh.faces(0)==8 && mesh.meshVertices(0)==9,"verify the geometry");
<<< "mesh result",mesh.meshVertices(0),mesh.faces(0) >>>;

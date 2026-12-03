// BLD-19.02: reflect a mesh across a plane and reverse reflected winding.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([1.0,0.0,0.0,1.0,1.0,0.0,1.0,0.0,1.0],[0,1,2]),"create the source triangle");

check(mesh.mirrorMeshFrom(source,0,0,3.0),"reflect across X = 3");
int triangles[6];
check(mesh.exportTriangles(0,triangles),"read reflected face indices");
check(mesh.vertexAt(0,3,0)==5 && triangles[3]==3 && triangles[4]==5 && triangles[5]==4,"verify the geometry");
<<< "result",mesh.vertexAt(0,3,0),triangles[3],triangles[4],triangles[5] >>>;

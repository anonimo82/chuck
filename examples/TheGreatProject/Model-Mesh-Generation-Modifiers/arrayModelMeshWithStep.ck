// BLD-19.01: make three mesh copies at progressive X offsets.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([1.0,0.0,0.0,1.0,1.0,0.0,1.0,0.0,1.0],[0,1,2]),"create the source triangle");
check(mesh.arrayMeshFrom(source,0,3,@(2,0,0)),"array the triangle");
check(mesh.meshVertices(0)==9 && mesh.faces(0)==3 && mesh.vertexAt(0,6,0)==5,"verify the geometry");
<<< "result",mesh.meshVertices(0),mesh.vertexAt(0,6,0) >>>;

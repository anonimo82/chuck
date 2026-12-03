// BLD-21.02: reduce a mesh by consolidating nearby vertices in cells.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,0.1,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,3,1,2,3]),"generate two triangles including a narrow one");
check(mesh.decimateFrom(source,0,0.5),"compute the topology modifier result");
check(mesh.meshVertices(0)==3 && mesh.faces(0)==1 && source.faces(0)==2,"verify the geometry");
<<< "result",mesh.meshVertices(0),mesh.faces(0) >>>;

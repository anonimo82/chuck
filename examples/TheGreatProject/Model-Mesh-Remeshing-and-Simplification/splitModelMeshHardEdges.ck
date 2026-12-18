// BLD-21.04: disconnect the vertex fans across a sharp crease.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0],[0,1,2,1,0,3]),"generate two triangles meeting at 90 degrees");
check(mesh.edgeSplitFrom(source,0,pi/4),"compute the topology modifier result");
check(mesh.meshVertices(0)==6 && mesh.edges(0)==6 && source.meshVertices(0)==4,"verify the geometry");
<<< "result",mesh.meshVertices(0),mesh.faces(0) >>>;

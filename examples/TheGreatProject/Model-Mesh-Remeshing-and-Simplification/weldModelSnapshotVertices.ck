// BLD-21.03: publish a welded copy while retaining source topology.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,0.0,-1.0,0.0,0.0],
      [0,1,2,3,2,4]),"generate a source with one coincident vertex pair");
check(mesh.weldFrom(source,0)==1,"compute the topology modifier result");
check(mesh.meshVertices(0)==4 && source.meshVertices(0)==5,"verify the geometry");
<<< "result",mesh.meshVertices(0),mesh.faces(0) >>>;

// BLD-25.02: smooth a vertex toward its edge neighbors.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");
check(mesh.sculptFrom(source,0,1,@(0,0,0),1,0.5,@(0,0,1),1),"smooth the selected neighborhood");
check(mesh.vertexAt(0,0,0)==0.5 && mesh.vertexAt(0,0,1)==0.5,"verify the result");
<<< "result",mesh.vertexAt(0,0,0),mesh.vertexAt(0,0,1) >>>;

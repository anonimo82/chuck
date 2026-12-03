// BLD-25.01: compare positive and negative draw strokes.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");
Model3D lowered;
check(mesh.sculptFrom(source,0,0,@(0,0,0),4,2,@(0,0,1),0) &&
      lowered.sculptFrom(source,0,0,@(0,0,0),4,-2,@(0,0,1),0),"draw and subtract at the same center");
check(mesh.vertexAt(0,0,2)==2 && lowered.vertexAt(0,0,2)==-2,"verify the result");
<<< "result",mesh.vertexAt(0,0,2),lowered.vertexAt(0,0,2) >>>;

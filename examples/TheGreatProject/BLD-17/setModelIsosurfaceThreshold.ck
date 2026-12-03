// BLD-17.02: move an isosurface by changing the scalar threshold.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[0.0,1.0,0.0,1.0,0.0,1.0,0.0,1.0] @=> float field[];
Model3D alternate;
check(mesh.createImplicitSurface(field,2,2,2,@(0,0,0),@(2,1,1),0.25) &&
      alternate.createImplicitSurface(field,2,2,2,@(0,0,0),@(2,1,1),0.75),"extract two thresholds from the same field");
check(mesh.vertexAt(0,0,0)==0.5 && alternate.vertexAt(0,0,0)==1.5,"verify the geometry");
<<< "result",mesh.vertexAt(0,0,0),alternate.vertexAt(0,0,0) >>>;

// BLD-17.01: extract a planar isosurface from a sampled scalar grid.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[0.0,1.0,0.0,1.0,0.0,1.0,0.0,1.0] @=> float field[];
check(mesh.createImplicitSurface(field,2,2,2,@(0,0,0),@(2,1,1),0.25),"extract the quarter-value plane");
check(mesh.faces(0)==8 && mesh.vertexAt(0,0,0)==0.5,"verify the geometry");
<<< "result",mesh.faces(0),mesh.vertexAt(0,0,0) >>>;

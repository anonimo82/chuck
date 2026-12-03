// BLD-26.02: remesh a sculpted closed surface with a voxel grid.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


Model3D source,mesh;
check(source.createIcosphere(1,0) && source.sculptFrom(source,0,4,@(0,0,1),1,0.05,@(0,0,0),1),"inflate the upper region of a sphere");
check(mesh.remeshFrom(source,0,0.37),"reconstruct a voxel-sampled surface");
check(mesh.faces(0)>20 && 3*mesh.faces(0)==2*mesh.edges(0),"verify the result");
<<< "result",source.faces(0),mesh.faces(0) >>>;

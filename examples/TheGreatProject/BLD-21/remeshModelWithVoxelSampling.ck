// BLD-21.01: reconstruct a closed mesh from sampled signed distances.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createIcosphere(1,0),"generate a closed coarse sphere");
check(mesh.remeshFrom(source,0,0.37),"compute the topology modifier result");
check(mesh.faces(0)>20 && 3*mesh.faces(0)==2*mesh.edges(0),"verify the geometry");
<<< "result",mesh.meshVertices(0),mesh.faces(0) >>>;

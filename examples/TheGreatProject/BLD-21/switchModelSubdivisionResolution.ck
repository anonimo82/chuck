// BLD-21.05: generate two independent levels of detail from a single base.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"generate the base triangle");
Model3D coarse;
check(coarse.multiresFrom(source,0,1) && coarse.faces(0)==4,"generate the first subdivision level");
check(mesh.multiresFrom(source,0,2),"compute the topology modifier result");
check(mesh.faces(0)==16 && mesh.meshVertices(0)==15 && source.faces(0)==1,"verify the geometry");
<<< "result",mesh.meshVertices(0),mesh.faces(0) >>>;

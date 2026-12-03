// BLD-26.01: refine edges that meet a sculpt brush region.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0],[0,1,2,0,2,3]),"create a two-triangle square");

check(mesh.refineSculptFrom(source,0,@(1,1,0),0.2,1.5,1),"split the long diagonal under the brush");
check(mesh.meshVertices(0)==5 && mesh.faces(0)==4 && source.faces(0)==2,"verify the result");
<<< "result",source.faces(0),mesh.faces(0) >>>;

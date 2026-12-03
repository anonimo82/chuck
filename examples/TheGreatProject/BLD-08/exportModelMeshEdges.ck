// BLD-08.02: read unique index pairs for mesh edges.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D model;
check(model.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create an indexed triangle");
int indices[6];
check(model.edges(0)==3 && model.exportEdges(0,indices),"export three pairs of vertex indices");
check(indices[0]==0 && indices[1]==1,"verify the result");
<<< "result",model.edges(0),indices[0],indices[1] >>>;

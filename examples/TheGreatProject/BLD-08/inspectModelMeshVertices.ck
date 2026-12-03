// BLD-08.01: read a mesh vertex by axis.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D model;
check(model.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create an indexed triangle");
check(model.meshVertices(0)==3 && model.vertexAt(0,1,0)==2 && model.vertexAt(0,2,1)==2,"verify the result");
<<< "result",model.meshVertices(0),model.vertexAt(0,1,0),model.vertexAt(0,2,1) >>>;

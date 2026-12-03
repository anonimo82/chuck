// BLD-08.03: inspect the vertex indices of a face.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D model;
check(model.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create an indexed triangle");
check(model.faces(0)==1 && model.faceSize(0,0)==3 && model.faceIndex(0,0,2)==2,"verify the result");
<<< "result",model.faceIndex(0,0,0),model.faceIndex(0,0,1),model.faceIndex(0,0,2) >>>;

// BLD-07.03: subdivide an icosphere twice.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D model;
check(model.createIcosphere(2.0,2),"generate subdivided triangles");
check(model.meshVertices(0)==162 && model.faces(0)==320,"verify the result");
<<< "result",model.meshVertices(0),model.faces(0) >>>;

// BLD-19.07: reveal a stable prefix of faces at each stage.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([1.0,0.0,0.0,1.0,1.0,0.0,1.0,0.0,1.0],[0,1,2]),"create the source triangle");
Model3D repeated;
check(repeated.arrayMeshFrom(source,0,3,@(2,0,0)),"make a source with three ordered faces");
for(1=>int count;count<=3;count++) {
    check(mesh.buildMeshFrom(repeated,0,count) && mesh.faces(0)==count,"reveal a larger prefix of the mesh");
    <<< "visible faces",mesh.faces(0) >>>;
}

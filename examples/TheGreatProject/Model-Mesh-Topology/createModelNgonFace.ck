// BLD-08.06: create a concave polygon with five corners.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createPolygonMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,1.0,1.0,0.0,0.0,2.0,0.0],
      [5],[0,1,2,3,4]),"create a concave pentagon");
check(mesh.faces(0)==1 && mesh.faceSize(0,0)==5,"verify the geometry");
<<< "mesh result",mesh.faceSize(0,0),mesh.triangulatedFaces(0) >>>;

// BLD-10.03: triangulate a concave polygon in place.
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
check(mesh.triangulateMesh(0),"apply the topology edit");
check(mesh.faces(0)==3 && mesh.faceSize(0,0)==3 && mesh.meshVertices(0)==5,"verify the geometry");
<<< "mesh result",mesh.meshVertices(0),mesh.faces(0) >>>;

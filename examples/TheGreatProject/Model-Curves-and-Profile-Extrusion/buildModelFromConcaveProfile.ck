// BLD-15.05: use a concave profile for a closed mesh.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[@(0,0,0),@(2,0,0),@(2,2,0),@(0.75,1,0),@(0,2,0)] @=> vec3 contour[];
check(mesh.extrudeProfile(contour,@(0,0,2)),"extrude a five-corner notched profile");
check(mesh.faces(0)==7 && mesh.faceSize(0,0)==5,"verify the geometry");
<<< "result",mesh.faceSize(0,0),mesh.faces(0) >>>;

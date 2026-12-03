// BLD-16.03: sweep a profile through one complete turn.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[@(1,0,0),@(1,0,2)] @=> vec3 contour[];
check(mesh.revolveProfile(contour,@(0,0,0),@(0,0,1),2*pi,8),"revolve the offset vertical profile");
check(mesh.meshVertices(0)==16 && mesh.faces(0)==16,"verify the geometry");
<<< "result",mesh.meshVertices(0),mesh.faces(0) >>>;

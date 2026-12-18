// BLD-19.03: sweep a profile through two turns with axial rise.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[@(1,0,0),@(2,0,0)] @=> vec3 profile[];
check(mesh.screwProfile(profile,@(0,0,0),@(0,0,1),4*pi,8,2.0),"make a helical sweep");
check(mesh.meshVertices(0)==18 && mesh.faces(0)==16,"verify the geometry");
<<< "result",mesh.meshVertices(0),mesh.faces(0) >>>;

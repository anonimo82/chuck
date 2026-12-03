// BLD-16.02: join differently sized profile sections with a closed loft.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[@(0,0,0),@(1,0,0),@(0,1,0),@(0,0,1),@(2,0,1),@(0,2,1)] @=> vec3 sections[];
check(mesh.loftProfiles(sections,3,1),"loft and cap two triangular profiles");
check(mesh.meshVertices(0)==6 && mesh.faces(0)==6,"verify the geometry");
<<< "result",mesh.meshVertices(0),mesh.faces(0) >>>;

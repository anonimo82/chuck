// BLD-15.04: extrude a sampled planar curve into a solid.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

vec3 contour[0];
for(0=>int i;i<12;i++) {
    2*pi*i/12.0=>float angle;
    contour<<@(Math.cos(angle),Math.sin(angle),0);
}
Model3D mesh;
check(mesh.extrudeProfile(contour,@(0,0,2)),"extrude a sampled circular boundary");
check(mesh.meshVertices(0)==24 && mesh.faces(0)==14,"verify the geometry");
<<< "result",mesh.meshVertices(0),mesh.faces(0) >>>;

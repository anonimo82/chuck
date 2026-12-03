// BLD-16.04: triangulate sections sampled from a parametric saddle.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

vec3 samples[0];
for(0=>int row;row<4;row++) {
    row/3.0=>float v;
    for(0=>int column;column<5;column++) {
        column/4.0=>float u;
        samples<<@(u,v,u*v);
    }
}
Model3D mesh;
check(mesh.loftProfiles(samples,5,0),"connect the sampled rows into an open surface");
check(mesh.meshVertices(0)==20 && mesh.faces(0)==24 && mesh.vertexAt(0,19,2)==1,"verify the geometry");
<<< "result",mesh.meshVertices(0),mesh.faces(0) >>>;

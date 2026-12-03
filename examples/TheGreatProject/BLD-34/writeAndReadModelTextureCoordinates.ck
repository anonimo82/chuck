// BLD-34.01: store and retrieve UV coordinates in vertex order.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create a planar triangle");
check(mesh.setUV(0,[0.0,0.0,1.0,0.0,0.0,1.0]),"assign one texture coordinate per vertex");

float coords[6];
check(mesh.exportUV(0,coords),"read channel-zero UVs");
check(coords[2]==1 && coords[3]==0 && coords[5]==1,"verify the result");
<<< "result",coords[2],coords[3],coords[5] >>>;

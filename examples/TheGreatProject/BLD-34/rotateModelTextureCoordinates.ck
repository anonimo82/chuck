// BLD-34.05: rotate UV coordinates before sampling a texture.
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

check(mesh.transformUV(0,[0.0,-1.0,1.0,1.0,0.0,0.0]),"rotate UVs by a quarter turn within the unit square");
float coords[6];
check(mesh.exportUV(0,coords),"read the rotated UVs");
check(coords[0]==1 && coords[1]==0 && coords[2]==1 && coords[3]==1,"verify the result");
<<< "result",coords[0],coords[1],coords[2],coords[3] >>>;

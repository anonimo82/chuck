// BLD-34.02: sample planar, cylindrical, spherical and cube-atlas UVs.
@import "../../../tools/multimedia/model/ModelUVLayout.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create a planar triangle");

float frame[0],coords[6];
float previews[4];
for(0=>int kind;kind<4;kind++) {
    check(ModelUVLayout.project(mesh,0,kind,frame) && mesh.exportUV(0,coords),"project into the chosen UV layout");
    coords[2]=>previews[kind];
    <<< "projection kind and U coordinate",kind,previews[kind] >>>;
}
check(previews[0]==1 && previews[1]==0.5 && previews[2]==0.5 && previews[3]!=1,"compare the projected layouts");

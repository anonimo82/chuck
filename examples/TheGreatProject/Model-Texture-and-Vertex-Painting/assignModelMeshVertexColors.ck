// BLD-28.02: assign independent RGBA values to mesh vertices.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create a planar triangle");

check(mesh.setColors(0,[1.0,0.0,0.0,1.0,0.0,1.0,0.0,0.5,0.0,0.0,1.0,1.0]),"assign red, green and blue vertex colors");
float colors[12];
check(mesh.exportColors(0,colors),"read the packed colors");
check(colors[0]==1 && colors[5]==1 && colors[7]==0.5 && colors[10]==1,"verify the result");
<<< "result",colors[0],colors[5],colors[7],colors[10] >>>;

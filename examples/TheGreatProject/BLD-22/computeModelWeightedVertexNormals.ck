// BLD-22.01: compare area and uniform weighting at an uneven crease.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0,0.0,0.0,0.5],[0,1,2,1,0,3]),"join two faces with unequal areas");
float areas[12],uniform[12];
check(mesh.computeWeightedNormals(0,0) && mesh.exportNormals(0,areas) &&
      mesh.computeWeightedNormals(0,1) && mesh.exportNormals(0,uniform),"evaluate both weighting choices");
check(Math.fabs(areas[2]-4*areas[1])<0.0001 && Math.fabs(uniform[1]-uniform[2])<0.0001,"verify the geometry");
<<< "result",areas[1],areas[2],uniform[1],uniform[2] >>>;

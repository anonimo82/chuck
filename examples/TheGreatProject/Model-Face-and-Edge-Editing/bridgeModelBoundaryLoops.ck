// BLD-09.05: bridge two corresponding boundary loops with quads.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createPolygonMesh(
      [0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0,
       0.0,0.0,1.0,2.0,0.0,1.0,2.0,2.0,1.0,0.0,2.0,1.0],
      [4,4],[3,2,1,0,4,5,6,7]),"create two parallel square caps");
check(mesh.bridgeLoops(0,[0,1,2,3],[4,5,6,7]),"add four connecting walls");
check(mesh.faces(0)==6 && mesh.edges(0)==12,"verify the geometry");
<<< "mesh result",mesh.faces(0),mesh.edges(0) >>>;

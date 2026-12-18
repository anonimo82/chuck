// BLD-19.04: give a planar surface thickness and closed sides.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createPolygonMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0],
      [4],[0,1,2,3]),"create a square plate");
check(mesh.solidifyFrom(source,0,0.25),"add an inward shell offset");
check(mesh.faces(0)==12 && mesh.vertexAt(0,4,2)==-0.25,"verify the geometry");
<<< "result",mesh.faces(0),mesh.vertexAt(0,4,2) >>>;

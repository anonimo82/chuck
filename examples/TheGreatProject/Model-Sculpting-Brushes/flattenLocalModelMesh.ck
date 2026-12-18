// BLD-25.03: flatten a local region toward the brush plane.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");
check(mesh.sculptFrom(source,0,2,@(0,0,1),2,1,@(0,0,1),0),"flatten toward a plane at Z = 1");
check(mesh.vertexAt(0,0,2)==0.5 && mesh.vertexAt(0,1,2)==0,"verify the result");
<<< "result",mesh.vertexAt(0,0,2),mesh.vertexAt(0,1,2) >>>;

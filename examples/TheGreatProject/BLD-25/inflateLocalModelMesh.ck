// BLD-25.05: inflate a mesh along its local vertex normals.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");
check(mesh.sculptFrom(source,0,4,@(0,0,0),4,1,@(1,0,0),1),"inflate from the center with smooth falloff");
check(mesh.vertexAt(0,0,2)==1 && mesh.vertexAt(0,1,2)==0.5,"verify the result");
<<< "result",mesh.vertexAt(0,0,2),mesh.vertexAt(0,1,2) >>>;

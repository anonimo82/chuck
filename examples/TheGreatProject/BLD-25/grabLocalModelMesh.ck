// BLD-25.06: multiply a supplied grab vector by local brush strength.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");
check(mesh.sculptFrom(source,0,5,@(0,0,0),4,0.5,@(2,1,0),0),"pull the mesh near the brush center");
check(mesh.vertexAt(0,0,0)==1 && mesh.vertexAt(0,0,1)==0.5,"verify the result");
<<< "result",mesh.vertexAt(0,0,0),mesh.vertexAt(0,0,1) >>>;

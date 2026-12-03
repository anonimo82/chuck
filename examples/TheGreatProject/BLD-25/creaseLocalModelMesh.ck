// BLD-25.04: sculpt a crease with a sharp central depression.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");
check(mesh.sculptFrom(source,0,3,@(0,0,0),4,2,@(0,0,1),0),"sculpt downward and pinch neighboring vertices");
check(mesh.vertexAt(0,0,2)==-2 && mesh.vertexAt(0,1,0)==1.75,"verify the result");
<<< "result",mesh.vertexAt(0,0,2),mesh.vertexAt(0,1,0) >>>;

// BLD-26.03: subdivide before applying a localized sculpt stroke.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0],[0,1,2,0,2,3]),"create a two-triangle square");

check(mesh.multiresFrom(source,0,1) && mesh.sculptFrom(mesh,0,0,@(1,1,0),0.3,0.25,@(0,0,1),0),"sculpt on the subdivided level");
check(mesh.faces(0)==8 && source.faces(0)==2,"verify the result");
<<< "result",source.faces(0),mesh.faces(0) >>>;

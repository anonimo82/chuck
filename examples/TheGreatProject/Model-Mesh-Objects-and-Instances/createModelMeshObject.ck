// BLD-02.01: attach a generated mesh object to a scene node.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

CubeGeometry geometry;
PhongMaterial material;
GMesh mesh(geometry,material);
GGen parent;
mesh --> parent;
check(mesh.parent()==parent && parent.child()==mesh,"verify the scene state");
<<< "result",parent.numChildren(),mesh.geometry().positions().size() >>>;

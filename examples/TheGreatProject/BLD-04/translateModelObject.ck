// BLD-04.03: translate an object without changing its local geometry.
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
mesh.pos(@(4,3,2));
check(mesh.pos()==@(4,3,2) && mesh.geometry()==geometry,"verify the scene state");
<<< "result",mesh.pos() >>>;

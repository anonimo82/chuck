// BLD-02.04: reuse geometry with independent object placement.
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
GMesh alternate(geometry,material);
alternate.posX(3.0);
check(mesh.geometry()==alternate.geometry() && mesh.pos().x==0 && alternate.pos().x==3,"verify the scene state");
<<< "result",mesh.pos(),alternate.pos() >>>;

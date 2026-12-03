// BLD-37.02: aim a directional light toward a target.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GScene scene;
GDirLight sun --> scene;
sun.pos(@(0,0,3));
sun.lookAt(@(0,0,0));
sun.intensity(1.25);
check(sun.parent()==scene && sun.forward().z< -0.999 && sun.intensity()==1.25,"verify the result");
<<< "result",sun.forward(),sun.intensity() >>>;

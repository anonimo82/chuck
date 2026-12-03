// BLD-37.05: set the scene ambient light color.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GScene scene;
scene.ambient(@(0.25,0.5,0.75));
check(scene.ambient()==@(0.25,0.5,0.75),"verify the result");
<<< "result",scene.ambient() >>>;

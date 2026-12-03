// BLD-37.01: place a point light with finite range in a model scene.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GScene scene;
GPointLight light --> scene;
light.pos(@(2,3,4));
light.radius(12);
light.intensity(2);
check(light.parent()==scene && light.radius()==12 && light.intensity()==2,"verify the result");
<<< "result",light.pos(),light.radius(),light.intensity() >>>;

// BLD-37.03: configure the inner and outer angles of a spotlight.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GScene scene;
GSpotLight light --> scene;
light.angleMin(0.2);
light.angleMax(0.5);
check(light.parent()==scene && Math.fabs(light.angleMin()-0.2)<0.00001 && light.angleMax()==0.5,"verify the result");
<<< "result",light.angleMin(),light.angleMax() >>>;

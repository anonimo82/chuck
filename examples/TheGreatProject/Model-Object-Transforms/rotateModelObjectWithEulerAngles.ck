// BLD-04.04: apply Euler rotation around the Z axis.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen node;
node.rot(@(0,0,pi/2));
node.posLocalToWorld(@(1,0,0))=>vec3 axis;
check(Math.fabs(axis.x)<0.00001 && Math.fabs(axis.y-1)<0.00001,"verify the scene state");
<<< "result",axis >>>;

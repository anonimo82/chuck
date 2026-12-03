// BLD-04.09: rotate a child about an explicit pivot node.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen parent;
GGen node --> parent;
parent.posX(4);
node.posX(2);
parent.rotZ(pi/2);
node.posWorld()=>vec3 world;
check(Math.fabs(world.x-4)<0.00001 && Math.fabs(world.y-2)<0.00001,"verify the scene state");
<<< "result",world >>>;

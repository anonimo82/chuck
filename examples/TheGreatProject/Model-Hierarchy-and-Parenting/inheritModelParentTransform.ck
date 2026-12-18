// BLD-05.03: inherit rotation and scaling from a parent.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen parent,node;
node --> parent;
node.posX(2);
parent.rotZ(pi/2);
parent.sca(@(2,1,1));
node.posWorld()=>vec3 world;
check(Math.fabs(world.x)<0.00001 && Math.fabs(world.y-4)<0.00001,"verify the result");
<<< "result",world >>>;

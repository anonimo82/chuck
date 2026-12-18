// BLD-04.06: scale each local axis independently.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen node;
node.sca(@(2,3,4));
node.posLocalToWorld(@(1,1,1))=>vec3 world;
check(world==@(2,3,4),"verify the scene state");
<<< "result",world >>>;

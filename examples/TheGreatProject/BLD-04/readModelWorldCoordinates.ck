// BLD-04.02: derive world coordinates from parent and child positions.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen parent;
GGen node --> parent;
parent.posX(10);
node.pos(@(2,3,4));
check(node.posWorld()==@(12,3,4),"verify the scene state");
<<< "result",node.posWorld() >>>;

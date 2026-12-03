// BLD-04.01: read object coordinates relative to its parent.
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
check(node.pos()==@(2,3,4),"verify the scene state");
<<< "result",node.pos() >>>;

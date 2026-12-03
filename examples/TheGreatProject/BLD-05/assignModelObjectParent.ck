// BLD-05.01: attach an object under a transform node.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen parent,node;
node --> parent;
check(node.parent()==parent && parent.child()==node,"verify the result");
<<< "result",parent.numChildren() >>>;

// BLD-05.02: detach an object from a hierarchy.
@import "ChuGL";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen parent,node;
node --> parent;
node.detachParent();
check(node.parent()==null && parent.numChildren()==0,"verify the result");
<<< "result",parent.numChildren() >>>;

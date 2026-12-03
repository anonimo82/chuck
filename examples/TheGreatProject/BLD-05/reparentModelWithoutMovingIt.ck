// BLD-05.04: change an object parent while preserving its world transform.
@import "../../../tools/multimedia/model/ModelSceneBridge.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen parent,node;
GGen target;
node --> parent;
parent.posX(4);
node.posX(2);
target.posX(10);
node.posWorld()=>vec3 before;
check(ModelSceneBridge.reparentPreservingWorld(node,target),"compute and apply the new local transform");
check(node.parent()==target && node.posWorld()==before && node.pos().x==-4,"verify the result");
<<< "result",before,node.posWorld(),node.pos() >>>;

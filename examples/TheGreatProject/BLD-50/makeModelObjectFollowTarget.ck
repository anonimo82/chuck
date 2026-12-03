// BLD-50.06: follow a target while retaining a world-space offset.
@import "../../../tools/multimedia/model/ModelTransformConstraints.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen driven,target;
GGen parent;
driven --> parent;
parent.posX(10);
target.pos(@(2,3,4));
check(ModelTransformConstraints.follow(driven,target,@(1,0,-1)),"apply the follow constraint");
check(driven.posWorld()==@(3,3,3),"verify the result");
<<< "result",driven.pos(),driven.posWorld() >>>;

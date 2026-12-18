// BLD-50.02: copy only local rotation from a target.
@import "../../../tools/multimedia/model/ModelTransformConstraints.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen driven,target;
target.rotZ(0.5);
target.posX(3);
check(ModelTransformConstraints.copyLocal(driven,target,2),"apply the rotation constraint");
check((driven.rot()-target.rot()).magnitude()<0.00001 && driven.pos().x==0,"verify the result");
<<< "result",driven.rot() >>>;

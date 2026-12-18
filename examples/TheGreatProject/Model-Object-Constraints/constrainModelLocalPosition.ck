// BLD-50.01: copy only local position from a target.
@import "../../../tools/multimedia/model/ModelTransformConstraints.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen driven,target;
target.pos(@(4,2,1));
target.sca(@(2,2,2));
check(ModelTransformConstraints.copyLocal(driven,target,1),"apply the position constraint");
check(driven.pos()==@(4,2,1) && driven.sca()==@(1,1,1),"verify the result");
<<< "result",driven.pos() >>>;

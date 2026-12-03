// BLD-50.03: copy only local scale from a target.
@import "../../../tools/multimedia/model/ModelTransformConstraints.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen driven,target;
target.sca(@(2,3,4));
target.posX(3);
check(ModelTransformConstraints.copyLocal(driven,target,4),"apply the scale constraint");
check(driven.sca()==@(2,3,4) && driven.pos().x==0,"verify the result");
<<< "result",driven.sca() >>>;

// BLD-50.04: orient an object toward a target using an up vector.
@import "../../../tools/multimedia/model/ModelTransformConstraints.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen driven,target;
target.pos(@(4,0,0));
check(ModelTransformConstraints.orient(driven,target,@(0,1,0)),"aim along the positive X axis");
check(driven.forward().x>0.99999,"verify the result");
<<< "result",driven.forward() >>>;

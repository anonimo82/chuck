// BLD-50.05: clamp the world distance from an object to its target.
@import "../../../tools/multimedia/model/ModelTransformConstraints.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen driven,target;
target.posX(2);
driven.posX(12);
check(ModelTransformConstraints.limitDistance(driven,target,1,3),"clamp a ten-unit separation to three units");
check(driven.posWorld().x==5,"verify the result");
<<< "result",driven.posWorld() >>>;

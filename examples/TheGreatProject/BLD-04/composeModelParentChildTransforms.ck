// BLD-04.08: compose parent scale and child translation.
@import "../../../tools/multimedia/model/ModelSceneBridge.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen parent;
GGen node --> parent;
parent.posX(4);
parent.sca(@(2,3,4));
node.pos(@(1,2,3));
float matrix[12];
check(ModelSceneBridge.worldAffine(node,matrix),"sample the composed transform");
check(matrix[0]==2 && matrix[3]==6 && matrix[7]==6 && matrix[11]==12,"verify the scene state");
<<< "result",matrix[3],matrix[7],matrix[11] >>>;

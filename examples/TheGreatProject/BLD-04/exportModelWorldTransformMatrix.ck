// BLD-04.07: read a world affine matrix with translation and scale.
@import "../../../tools/multimedia/model/ModelSceneBridge.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen node;
node.pos(@(4,5,6));
node.sca(@(2,3,4));
float matrix[12];
check(ModelSceneBridge.worldAffine(node,matrix),"export the row-major 3 by 4 transform");
check(matrix[0]==2 && matrix[5]==3 && matrix[10]==4 && matrix[3]==4,"verify the scene state");
<<< "result",matrix[0],matrix[5],matrix[10],matrix[3],matrix[7],matrix[11] >>>;

// BLD-03.01: create an empty model collection.
@import "../../../tools/multimedia/model/ModelSceneCollection.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelSceneCollection group;
check(group.objectCount()==0 && group.collectionCount()==0,"verify the scene state");
<<< "result",group.objectCount(),group.collectionCount() >>>;

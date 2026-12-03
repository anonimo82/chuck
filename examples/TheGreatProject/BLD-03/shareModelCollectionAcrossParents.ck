// BLD-03.05: reference a shared child collection from two parents.
@import "../../../tools/multimedia/model/ModelSceneCollection.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelSceneCollection group;
ModelSceneCollection left,right,shared;
GGen item;
GGen @ found[0];
check(shared.addObject(item) && left.addCollection(shared) && right.addCollection(shared) &&
      group.addCollection(left) && group.addCollection(right),"share the nested collection");
check(left.collectionAt(0)==right.collectionAt(0) && group.collectObjects(found) && found.size()==1,"verify the scene state");
<<< "result",group.collectionCount(),found.size() >>>;

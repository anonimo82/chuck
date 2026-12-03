// BLD-03.02: reference an object from a collection without reparenting it.
@import "../../../tools/multimedia/model/ModelSceneCollection.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelSceneCollection group;
GGen parent;
GGen item --> parent;
check(group.addObject(item),"register the object");
check(group.objectAt(0)==item && item.parent()==parent,"verify the scene state");
<<< "result",group.objectCount(),parent.numChildren() >>>;

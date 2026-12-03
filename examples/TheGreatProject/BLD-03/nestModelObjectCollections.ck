// BLD-03.03: traverse a nested collection hierarchy.
@import "../../../tools/multimedia/model/ModelSceneCollection.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelSceneCollection group;
ModelSceneCollection child,leaf;
GGen item;
GGen @ found[0];
check(child.addCollection(leaf) && leaf.addObject(item) && group.addCollection(child),"nest two collection levels");
check(group.collectObjects(found) && found.size()==1 && found[0]==item,"traverse the collection hierarchy");
<<< "objects reached",found.size() >>>;

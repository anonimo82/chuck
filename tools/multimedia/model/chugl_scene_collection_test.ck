@import "ModelSceneCollection.ck";

fun void check(int condition, string label) {
    if(!condition) {
        <<< "FAIL", label >>>;
        me.exit();
    }
    <<< "PASS", label >>>;
}

ModelSceneCollection root, left, right, common;
GGen parent;
GGen leaf --> parent;
GGen extra;
GGen @ flat[0];
check(root.objectCount()==0 && root.collectionCount()==0, "empty collection");
check(root.objectAt(-1)==null && root.collectionAt(0)==null, "invalid lookups");
check(!left.addObject(null) && !root.addCollection(null), "reject null entries");
check(left.addObject(leaf) && right.addObject(leaf), "object can belong to two collections");
check(!left.addObject(leaf) && left.objectCount()==1, "reject duplicate object");
check(left.objectAt(0)==leaf && leaf.parent()==parent, "membership keeps graph parent");
check(root.addCollection(left) && root.addCollection(right), "nest collections");
check(!root.addCollection(left) && root.collectionAt(1)==right, "reject duplicate child");
check(left.addCollection(common) && right.addCollection(common), "share nested collection");
check(!root.addCollection(root) && !common.addCollection(root), "reject direct and indirect cycles");
check(common.collectionCount()==0 && root.collectionCount()==2, "rejected cycles preserve links");
check(common.addObject(extra) && root.addObject(parent), "populate shared collection and root");
check(root.collectObjects(flat) && flat.size()==3 &&
      flat[0]==parent && flat[1]==leaf && flat[2]==extra, "breadth-first unique objects");
check(left.removeObject(leaf) && !left.removeObject(leaf) &&
      right.objectAt(0)==leaf, "remove just one membership");
check(left.removeCollection(common) && !left.removeCollection(common) &&
      right.collectionAt(0)==common, "remove just one collection link");
check(left.collectObjects(flat) && flat.size()==0, "empty result replaces output");
check(root.collectObjects(flat) && flat.size()==3 && leaf.parent()==parent,
      "shared links and scene graph still intact");
check(!root.collectObjects(null) && root.objectAt(0)==parent, "reject null output");

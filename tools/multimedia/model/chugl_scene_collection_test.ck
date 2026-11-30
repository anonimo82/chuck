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

ModelSceneCollection renderable, subset;
check(renderable.instantiateMeshes()==null, "empty collection has no mesh instance");
GGen sourceRoot;
sourceRoot.pos(@(4.0,2.0,0.0));
sourceRoot.rotZ(0.4);
sourceRoot.sca(@(2.0,1.0,1.0));
CubeGeometry geometry;
PhongMaterial material;
GMesh sourceMesh(geometry,material) --> sourceRoot;
sourceMesh.pos(@(1.0,3.0,0.0));
sourceMesh.rotY(0.3);
sourceMesh.shadowed(0);
GMesh nestedMesh(geometry,material) --> sourceMesh;
nestedMesh.pos(@(0.0,0.0,2.0));
check(renderable.addObject(nestedMesh) && subset.addObject(nestedMesh) &&
      subset.addObject(sourceMesh) && renderable.addCollection(subset),
      "collect nested meshes including repeated membership");
renderable.instantiateMeshes() @=> GGen viewA;
renderable.instantiateMeshes() @=> GGen viewB;
check(viewA!=null && viewB!=null && viewA!=viewB &&
      viewA.numChildren()==1 && viewB.numChildren()==1, "separate instance roots");
viewA.child().child() $ GMesh @=> GMesh meshA;
viewB.child().child() $ GMesh @=> GMesh meshB;
meshA.child() $ GMesh @=> GMesh nestedA;
check(meshA!=sourceMesh && meshA!=meshB && nestedA.parent()==meshA &&
      meshA.numChildren()==1, "copy each mesh once under its ancestor");
check(meshA.geometry()==geometry && meshB.material()==material &&
      nestedA.geometry()==geometry && meshA.shadowed()==0, "share render resources");
check((meshA.posWorld()-sourceMesh.posWorld()).magnitude()<0.00001 &&
      (nestedA.posWorld()-nestedMesh.posWorld()).magnitude()<0.00001,
      "preserve initial world positions");
check((nestedA.posLocalToWorld(@(1.0,0.5,0.75))-
      nestedMesh.posLocalToWorld(@(1.0,0.5,0.75))).magnitude()<0.00001,
      "preserve composed rotation and nonuniform scale");
viewA.posX(10.0);
check(Math.fabs(meshA.posWorld().x-meshB.posWorld().x-10.0)<0.00001 &&
      sourceMesh.parent()==sourceRoot && nestedMesh.parent()==sourceMesh,
      "independent placement keeps sources attached");
sourceMesh.posX(2.0);
check(meshA.pos().x==1.0 && meshB.pos().x==1.0,
      "instance transforms are snapshots");
check(renderable.addObject(extra) && renderable.instantiateMeshes()==null &&
      viewA.numChildren()==1 && extra.parent()==null,
      "unsupported member leaves source and existing views untouched");
viewA.detachSubgraph();
viewB.detachSubgraph();

check(renderable.removeObject(extra), "remove unsupported view member");
ModelSceneCollection includeOne, excludeOne, excludeAll, noObjects, outside;
check(includeOne.addObject(nestedMesh) && includeOne.addObject(extra) &&
      excludeOne.addObject(sourceMesh), "define object filters");
check(excludeAll.addCollection(subset), "define nested collection exclusion");
check(outside.addObject(extra), "define filter outside source collection");
renderable.instantiateView(includeOne,excludeOne) @=> GGen isolatedView;
check(isolatedView!=null && isolatedView.numChildren()==1, "isolate one source object");
isolatedView.child().child() @=> GGen transformProxy;
check(!transformProxy.isa(GMesh) && transformProxy.numChildren()==1 &&
      transformProxy.child().isa(GMesh), "excluded parent survives as transform proxy");
check((transformProxy.child().posWorld()-nestedMesh.posWorld()).magnitude()<0.00001,
      "isolated descendant retains world placement");
renderable.instantiateView(includeOne,excludeAll) @=> GGen precedenceView;
check(precedenceView!=null && precedenceView.numChildren()==0,
      "nested exclusion wins over inclusion");
renderable.instantiateView(noObjects,null) @=> GGen emptyView;
check(emptyView!=null && emptyView.numChildren()==0, "empty include hides all objects");
renderable.instantiateView(outside,null) @=> GGen outsideView;
check(outsideView!=null && outsideView.numChildren()==0,
      "inclusion cannot add objects outside the source");
renderable.instantiateView(null,null) @=> GGen fullView;
check(fullView!=null && fullView.child().child().isa(GMesh),
      "null filters show the entire source");
GScene isolatedScene, fullScene;
isolatedView --> isolatedScene;
fullView --> fullScene;
GG.scene(isolatedScene);
check(GG.scene()==isolatedScene && isolatedView.parent()==isolatedScene &&
      fullView.parent()==fullScene, "independent scene views");
GG.scene(fullScene);
check(GG.scene()==fullScene && sourceMesh.parent()==sourceRoot &&
      nestedMesh.parent()==sourceMesh, "view selection leaves source unchanged");
isolatedView.detachSubgraph();
fullView.detachSubgraph();

vec3 placementRotations[0];
ModelSceneCollection.instantiateAt(sourceMesh,[@(2.0,3.0,4.0),@(5.0,6.0,7.0)],
    [@(1.0,1.0,1.0),@(2.0,3.0,4.0)],placementRotations) @=> GGen placements;
check(placements!=null && placements.numChildren()==2, "two placement instances");
placements.child() $ GMesh @=> GMesh placement;
check(placement.geometry()==sourceMesh.geometry() && placement.material()==sourceMesh.material(),
      "placement shares geometry and material");
check((placement.pos()-@(2.0,3.0,4.0)).magnitude()<0.00001 ||
      (placement.pos()-@(5.0,6.0,7.0)).magnitude()<0.00001, "placement is root-local");
check(ModelSceneCollection.instantiateAt(sourceMesh,[@(2.0,3.0,4.0)],
      [@(1.0,1.0,1.0)],[@(0.0,0.0,0.0),@(0.0,0.0,0.0)])==null,
      "reject mismatched rotation count");

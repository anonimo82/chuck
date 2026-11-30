@import "ChuGL";

// A collection references objects without changing the ChuGL scene graph.
public class ModelSceneCollection {
    GGen @ members[0];
    ModelSceneCollection @ children[0];

    fun int objectCount() { return members.size(); }
    fun int collectionCount() { return children.size(); }

    fun GGen objectAt(int index) {
        if(index<0 || index>=members.size()) return null;
        return members[index];
    }

    fun ModelSceneCollection collectionAt(int index) {
        if(index<0 || index>=children.size()) return null;
        return children[index];
    }

    fun int addObject(GGen object) {
        if(object==null || members.size()>=4096) return 0;
        for(auto member : members)
            if(member==object) return 0;
        members << object;
        return 1;
    }

    fun int removeObject(GGen object) {
        if(object==null) return 0;
        for(0 => int i; i<members.size(); i++) {
            if(members[i]!=object) continue;
            members.erase(i);
            return 1;
        }
        return 0;
    }

    fun static int containsCollection(ModelSceneCollection list[], ModelSceneCollection target) {
        for(auto entry : list)
            if(entry==target) return 1;
        return 0;
    }

    // Breadth-first traversal with identity deduplication for shared children.
    fun static int walk(ModelSceneCollection root, ModelSceneCollection visited[]) {
        visited << root;
        for(0 => int i; i<visited.size(); i++) {
            for(auto child : visited[i].children) {
                if(containsCollection(visited,child)) continue;
                if(visited.size()>=4096) return 0;
                visited << child;
            }
        }
        return 1;
    }

    fun int addCollection(ModelSceneCollection child) {
        if(child==null || children.size()>=4096 || containsCollection(children,child))
            return 0;
        ModelSceneCollection @ reachable[0];
        if(!walk(child,reachable) || containsCollection(reachable,this)) return 0;
        children << child;
        return 1;
    }

    fun int removeCollection(ModelSceneCollection child) {
        if(child==null) return 0;
        for(0 => int i; i<children.size(); i++) {
            if(children[i]!=child) continue;
            children.erase(i);
            return 1;
        }
        return 0;
    }

    fun int collectObjects(GGen output[]) {
        if(output==null) return 0;
        ModelSceneCollection @ visited[0];
        if(!walk(this,visited)) return 0;
        GGen @ found[0];
        for(auto group : visited) {
            for(auto member : group.members) {
                0 => int duplicate;
                for(auto prior : found) {
                    if(prior!=member) continue;
                    1 => duplicate;
                    break;
                }
                if(duplicate) continue;
                if(found.size()>=4096) return 0;
                found << member;
            }
        }
        output.clear();
        for(auto member : found) output << member;
        return 1;
    }

    fun static int objectIndex(GGen objects[], GGen target) {
        for(0 => int i; i<objects.size(); i++)
            if(objects[i]==target) return i;
        return -1;
    }

    // Capture the selected meshes and their ancestor transforms under a new root.
    fun GGen instantiateMeshes() {
        GGen @ selected[0];
        if(!collectObjects(selected) || selected.size()==0) return null;
        return instantiateSelection(selected);
    }

    fun GGen instantiateView(ModelSceneCollection include, ModelSceneCollection exclude) {
        GGen @ candidates[0], included[0], excluded[0], visible[0];
        if(!collectObjects(candidates)) return null;
        if(include!=null && !include.collectObjects(included)) return null;
        if(exclude!=null && !exclude.collectObjects(excluded)) return null;
        for(auto candidate : candidates) {
            if(include!=null && objectIndex(included,candidate)<0) continue;
            if(objectIndex(excluded,candidate)>=0) continue;
            visible << candidate;
        }
        return instantiateSelection(visible);
    }

    // Placements are absolute in the returned root's local coordinates.
    fun static GGen instantiateAt(GMesh source, vec3 positions[], vec3 scales[], vec3 rotations[]) {
        if(source==null || source.geometry()==null || source.material()==null ||
           positions==null || scales==null || rotations==null) return null;
        positions.size() => int count;
        if(count<1 || count>4096 || (scales.size()!=0 && scales.size()!=count) ||
           (rotations.size()!=0 && rotations.size()!=count)) return null;
        for(0 => int i; i<count; i++) {
            if(!validPlacement(positions[i])) return null;
            if(scales.size() && !validPlacement(scales[i])) return null;
            if(rotations.size() && !validPlacement(rotations[i])) return null;
        }
        GGen root;
        for(0 => int i; i<count; i++) {
            GMesh member(source.geometry(),source.material());
            member.shadowed(source.shadowed());
            member.pos(positions[i]);
            if(scales.size()) member.sca(scales[i]);
            if(rotations.size()) member.rot(rotations[i]);
            member --> root;
        }
        return root;
    }

    fun static int validPlacement(vec3 point) {
        return Math.fabs(point.x)<=1e9 && Math.fabs(point.y)<=1e9 && Math.fabs(point.z)<=1e9;
    }

    fun static GGen instantiateSelection(GGen selected[]) {
        return instantiateSelection(selected,null);
    }

    fun static GGen instantiateSelection(GGen selected[], Material overrides[]) {
        if(selected==null || selected.size()>4096) return null;
        if(overrides!=null && overrides.size()!=selected.size()) return null;
        GGen @ originals[0];
        int parents[0];
        for(auto member : selected) {
            if(member==null || !member.isa(GMesh)) return null;
            member $ GMesh @=> GMesh mesh;
            if(mesh.geometry()==null || mesh.material()==null) return null;

            GGen @ path[0];
            member @=> GGen cursor;
            -1 => int parentSlot;
            while(cursor!=null) {
                objectIndex(originals,cursor) => parentSlot;
                if(parentSlot>=0) break;
                if(originals.size()+path.size()>=4096) return null;
                path << cursor;
                cursor.parent() @=> cursor;
            }
            for(path.size()-1 => int i; i>=0; i--) {
                originals << path[i];
                parents << parentSlot;
                originals.size()-1 => parentSlot;
            }
        }

        GGen instanceRoot;
        GGen @ copies[0];
        for(0 => int i; i<originals.size(); i++) {
            originals[i] @=> GGen original;
            GGen @ copyNode;
            objectIndex(selected,original) => int selectionIndex;
            if(selectionIndex>=0) {
                original $ GMesh @=> GMesh sourceMesh;
                sourceMesh.material() @=> Material appearance;
                if(overrides!=null && overrides[selectionIndex]!=null)
                    overrides[selectionIndex] @=> appearance;
                GMesh copyMesh(sourceMesh.geometry(),appearance);
                copyMesh.shadowed(sourceMesh.shadowed());
                copyMesh @=> copyNode;
            } else new GGen @=> copyNode;
            copyNode.pos(original.pos());
            copyNode.rot(original.rot());
            copyNode.sca(original.sca());
            if(parents[i]<0) copyNode --> instanceRoot;
            else copyNode --> copies[parents[i]];
            copies << copyNode;
        }
        return instanceRoot;
    }
}

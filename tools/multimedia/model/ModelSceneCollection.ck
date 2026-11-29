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
}

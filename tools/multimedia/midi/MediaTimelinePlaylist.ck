@import "./MediaTimelineRegion.ck";

public class MediaTimelinePlaylist {
    MediaTimelineRegion @ regions[0];

    fun int add(int source, int offset, int start, int length) {
        if(regions.size()>=4096) return -1;
        MediaTimelineRegion region;
        if(!region.set(source,offset,start,length)) return -1;
        regions << region;
        return regions.size()-1;
    }

    fun MediaTimelineRegion at(int index) {
        if(index<0 || index>=regions.size()) return null;
        return regions[index];
    }

    fun int remove(int index) {
        if(at(index)==null) return 0;
        regions.erase(index);
        return 1;
    }

    fun int insert(int index, int source, int offset, int start, int length) {
        if(index<0 || index>regions.size() || add(source,offset,start,length)<0) return 0;
        regions[regions.size()-1] @=> MediaTimelineRegion inserted;
        for(regions.size()-1=>int i; i>index; i--) regions[i-1] @=> regions[i];
        inserted @=> regions[index];
        return 1;
    }

    fun int concatenate(int indices[], int start) {
        if(indices==null || indices.size()<1 || indices.size()>regions.size() ||
           start<0 || start>1000000000) return 0;
        int used[regions.size()], positions[indices.size()];
        start=>int position;
        for(0=>int i; i<indices.size(); i++) {
            indices[i]=>int index;
            at(index) @=> MediaTimelineRegion region;
            if(region==null || used[index] || region.length<1 ||
               position>1000000000-region.length) return 0;
            1=>used[index];
            position=>positions[i];
            region.length +=> position;
        }
        for(0=>int i; i<indices.size(); i++) positions[i]=>regions[indices[i]].start;
        return 1;
    }

    fun int trim(int index, int first, int length) {
        at(index) @=> MediaTimelineRegion region;
        if(region==null || first<0 || length<1 || first>region.length-length) return 0;
        return region.set(region.source,region.offset+first,region.start+first,length);
    }

    fun int split(int index, int point) {
        at(index) @=> MediaTimelineRegion region;
        if(region==null || point<1 || point>=region.length) return 0;
        if(regions.size()>=4096) return 0;
        region.duplicate() @=> MediaTimelineRegion tail;
        if(tail==null || !tail.set(region.source,region.offset+point,region.start+point,region.length-point))
            return 0;
        regions << tail;
        for(regions.size()-1=>int i; i>index+1; i--) regions[i-1] @=> regions[i];
        tail @=> regions[index+1];
        point=>region.length;
        return 1;
    }

    fun int join(int index) {
        at(index) @=> MediaTimelineRegion first;
        at(index+1) @=> MediaTimelineRegion next;
        if(first==null || next==null || first.source!=next.source ||
           first.start+first.length!=next.start || first.offset+first.length!=next.offset ||
           !first.set(first.source,first.offset,first.start,first.length+next.length)) return 0;
        return remove(index+1);
    }

    fun MediaTimelinePlaylist duplicate() {
        MediaTimelinePlaylist copy;
        for(auto region : regions) {
            if(region==null) return null;
            region.duplicate() @=> MediaTimelineRegion item;
            if(item==null) return null;
            copy.regions << item;
        }
        return copy;
    }

    fun int groupRegions(int indices[], int groupId) {
        if(indices==null || indices.size()<1 || indices.size()>regions.size() || groupId<0) return 0;
        for(auto index : indices)
            if(at(index)==null) return 0;
        for(auto index : indices) groupId=>regions[index].group;
        return 1;
    }

    fun int moveGroup(int groupId, int delta) {
        if(groupId<1 || delta< -1000000000 || delta>1000000000) return 0;
        0=>int count;
        for(auto region : regions) {
            if(region==null) return 0;
            if(region.group!=groupId) continue;
            if(region.start+delta<0 || region.start+delta>1000000000-region.length) return 0;
            count++;
        }
        for(auto region : regions)
            if(region.group==groupId) delta +=> region.start;
        return count>0;
    }

    fun int rippleDelete(int first, int length) {
        if(first<0 || length<1 || first>1000000000-length) return 0;
        first+length=>int end;
        MediaTimelineRegion @ staged[0];
        for(auto region : regions) {
            if(region==null) return 0;
            region.start+region.length=>int last;
            if(region.start<first) {
                region.duplicate() @=> MediaTimelineRegion left;
                if(left==null) return 0;
                (Math.min(last,first) $ int)-left.start=>left.length;
                staged<<left;
            }
            if(last>end) {
                region.duplicate() @=> MediaTimelineRegion right;
                if(right==null) return 0;
                Math.max(region.start,end) $ int=>int limit;
                if(!right.set(region.source,region.offset+limit-region.start,
                              limit-length,last-limit)) return 0;
                staged<<right;
            }
            if(staged.size()>4096) return 0;
        }
        staged @=> regions;
        return 1;
    }
}

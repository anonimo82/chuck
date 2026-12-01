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
        if(add(region.source,region.offset+point,region.start+point,region.length-point)<0) return 0;
        regions[regions.size()-1] @=> MediaTimelineRegion tail;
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
        for(auto region : regions)
            if(region==null || copy.add(region.source,region.offset,region.start,region.length)<0)
                return null;
        return copy;
    }
}

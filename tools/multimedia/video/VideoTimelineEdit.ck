@import "./VideoTimeline.ck";

public class VideoTimelineEdit {
    fun static MediaTimelinePlaylist track(VideoTimeline timeline, int index) {
        if(timeline==null || index<0 || index>=timeline.tracks.size()) return null;
        return timeline.tracks[index];
    }

    fun static MediaTimelineRegion copy(VideoTimeline timeline, int trackIndex, int index) {
        track(timeline,trackIndex) @=> MediaTimelinePlaylist playlist;
        if(playlist==null || playlist.at(index)==null) return null;
        return playlist.at(index).duplicate();
    }

    fun static MediaTimelineRegion cut(VideoTimeline timeline, int trackIndex, int index) {
        copy(timeline,trackIndex,index) @=> MediaTimelineRegion clip;
        if(clip!=null) track(timeline,trackIndex).remove(index);
        return clip;
    }

    fun static int remove(VideoTimeline timeline, int trackIndex, int index) {
        track(timeline,trackIndex) @=> MediaTimelinePlaylist playlist;
        return playlist!=null && playlist.remove(index);
    }

    fun static int split(VideoTimeline timeline, int trackIndex, int index, int position) {
        track(timeline,trackIndex) @=> MediaTimelinePlaylist playlist;
        if(playlist==null || playlist.at(index)==null) return 0;
        return playlist.split(index,position-playlist.at(index).start);
    }

    fun static int canPlace(VideoTimeline timeline, MediaTimelineRegion region,
                            int offset, int start, int count) {
        if(timeline==null || region==null) return 0;
        region.source=>int id;
        return id>=0 && id<timeline.sources.size() && count>=1 && start>=0 &&
               start<=1000000000-count && offset>=0 && offset<=timeline.sources[id].length-count;
    }

    fun static int setInOut(VideoTimeline timeline, int trackIndex, int index, int first, int end) {
        track(timeline,trackIndex) @=> MediaTimelinePlaylist playlist;
        if(playlist==null || first<0 || end<=first || end>1000000000) return 0;
        playlist.at(index) @=> MediaTimelineRegion region;
        if(region==null || !canPlace(timeline,region,first,region.start,end-first)) return 0;
        return region.set(region.source,first,region.start,end-first);
    }

    fun static int slip(VideoTimeline timeline, int trackIndex, int index, int delta) {
        track(timeline,trackIndex) @=> MediaTimelinePlaylist playlist;
        if(playlist==null || delta< -1000000000 || delta>1000000000) return 0;
        playlist.at(index) @=> MediaTimelineRegion region;
        if(region==null || !canPlace(timeline,region,region.offset+delta,region.start,region.length)) return 0;
        delta+=>region.offset;
        return 1;
    }

    fun static int roll(VideoTimeline timeline, int trackIndex, int leftIndex, int rightIndex, int delta) {
        track(timeline,trackIndex) @=> MediaTimelinePlaylist playlist;
        if(playlist==null || delta< -1000000000 || delta>1000000000) return 0;
        playlist.at(leftIndex) @=> MediaTimelineRegion left;
        playlist.at(rightIndex) @=> MediaTimelineRegion right;
        if(left==null || right==null || left.start+left.length!=right.start ||
           !canPlace(timeline,left,left.offset,left.start,left.length+delta) ||
           !canPlace(timeline,right,right.offset+delta,right.start+delta,right.length-delta)) return 0;
        delta+=>left.length;
        delta+=>right.offset;
        delta+=>right.start;
        delta-=>right.length;
        return 1;
    }

    fun static int appendSlice(MediaTimelineRegion region, int first, int end, int delta,
                               MediaTimelineRegion staged[]) {
        if(first>=end) return 1;
        if(staged.size()>=4096) return 0;
        region.duplicate() @=> MediaTimelineRegion slice;
        if(slice==null || !slice.set(region.source,region.offset+first-region.start,
                                    first+delta,end-first)) return 0;
        staged << slice;
        return 1;
    }

    fun static int paste(VideoTimeline timeline, int trackIndex, MediaTimelineRegion clip, int position) {
        return paste(timeline,trackIndex,clip,position,0);
    }

    // Insert shifts the tail. Overwrite trims only the covered interval.
    fun static int paste(VideoTimeline timeline, int trackIndex, MediaTimelineRegion clip,
                         int position, int overwrite) {
        track(timeline,trackIndex) @=> MediaTimelinePlaylist playlist;
        if(playlist==null || clip==null || (overwrite!=0 && overwrite!=1) ||
           !canPlace(timeline,clip,clip.offset,position,clip.length)) return 0;
        MediaTimelineRegion @ staged[0];
        (overwrite ? position+clip.length : position)=>int nextStart;
        (overwrite ? 0 : clip.length)=>int shift;
        for(auto region : playlist.regions) {
            region.start+region.length=>int end;
            if(!appendSlice(region,region.start,Math.min(end,position)$int,0,staged) ||
               !appendSlice(region,Math.max(region.start,nextStart)$int,end,shift,staged)) return 0;
        }
        if(!appendSlice(clip,clip.start,clip.start+clip.length,position-clip.start,staged)) return 0;
        0=>staged[staged.size()-1].group;
        staged @=> playlist.regions;
        return 1;
    }

    fun static int duplicate(VideoTimeline timeline, int trackIndex, int index, int position) {
        return paste(timeline,trackIndex,copy(timeline,trackIndex,index),position);
    }

    fun static int rippleDelete(VideoTimeline timeline, int trackIndex, int first, int count) {
        track(timeline,trackIndex) @=> MediaTimelinePlaylist playlist;
        return playlist!=null && playlist.rippleDelete(first,count);
    }

    fun static int link(VideoTimeline timeline, int videoTrack, int videoClip,
                        int audioTrack, int audioClip, int group) {
        track(timeline,videoTrack) @=> MediaTimelinePlaylist video;
        if(video==null || audioTrack<0 || audioTrack>=timeline.sound.tracks.size() ||
           group<1 || video.at(videoClip)==null) return 0;
        timeline.sound.tracks[audioTrack].selected() @=> MediaTimelinePlaylist audio;
        if(timeline.sound.tracks[audioTrack].midi || audio==null || audio.at(audioClip)==null) return 0;
        group=>video.at(videoClip).group;
        group=>audio.at(audioClip).group;
        return 1;
    }

    fun static int moveLinked(VideoTimeline timeline, int group, int delta) {
        if(timeline==null || timeline.fpsNumerator<1 || group<1 ||
           delta< -1000000000 || delta>1000000000) return 0;
        1000000000=>int anchor;
        MediaTimelineRegion @ edits[0];
        int positions[0];
        for(auto playlist : timeline.tracks) for(auto region : playlist.regions) {
            if(region.group!=group) continue;
            if(region.start+delta<0 || region.start+delta>1000000000-region.length) return 0;
            Math.min(anchor,region.start)$int=>anchor;
            edits << region;
            positions << (region.start+delta);
        }
        if(!edits.size()) return 0;
        timeline.sound.rate$float*timeline.fpsDenominator/timeline.fpsNumerator=>float ratio;
        (Math.round((anchor+delta)*ratio)-Math.round(anchor*ratio))$int=>int samples;
        for(auto audio : timeline.sound.tracks) if(!audio.midi && audio.selected()!=null)
            for(auto region : audio.selected().regions) {
                if(region.group!=group) continue;
                if(region.start+samples<0 || region.start+samples>1000000000-region.length) return 0;
                edits << region;
                positions << (region.start+samples);
            }
        for(0=>int i;i<edits.size();i++) positions[i]=>edits[i].start;
        return 1;
    }
}

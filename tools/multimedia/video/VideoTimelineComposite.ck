@import "./VideoTimelineRetime.ck";
@import "./VideoFrameComposite.ck";

public class VideoTimelineComposite {
    fun static int transition(VideoTimeline timeline, int a, int b, int mask,
                              int firstA, int firstB, int firstMask, int count,
                              int kind, float angle, float feather) {
        if(!VideoTimelineRetime.valid(timeline,a) || !VideoTimelineRetime.valid(timeline,b) ||
           (kind>=4 && !VideoTimelineRetime.valid(timeline,mask)) ||
           count<2 || count>256 || timeline.width*timeline.height*count>16777216 ||
           firstA<0 || firstB<0 || firstMask<0 ||
           firstA>timeline.sources[a].length-count || firstB>timeline.sources[b].length-count ||
           (kind>=4 && firstMask>timeline.sources[mask].length-count)) return -1;
        VideoTimelineSource output;
        for(0=>int i;i<count;i++) {
            VideoTimelineRetime.sample(timeline,a,firstA+i) @=> RasterImage from;
            VideoTimelineRetime.sample(timeline,b,firstB+i) @=> RasterImage to;
            RasterImage left, right, matte, frame;
            if(!normalized(timeline,from,left) || !normalized(timeline,to,right)) return -1;
            if(kind>=4 && !normalized(timeline,VideoTimelineRetime.sample(timeline,mask,firstMask+i),matte)) return -1;
            if(!VideoFrameComposite.transition(left,right,matte,kind,i$float/(count-1),angle,feather,frame)) return -1;
            output.frames << frame;
        }
        count=>output.length;
        return timeline.addSource(output);
    }

    fun static int between(VideoTimeline timeline, int fromTrack, int fromClip,
                           int toTrack, int toClip, int outputTrack, int mask,
                           int kind, float angle, float feather) {
        if(timeline==null || fromTrack<0 || toTrack<0 || outputTrack<0 ||
           fromTrack>=timeline.tracks.size() || toTrack>=timeline.tracks.size() ||
           outputTrack>=timeline.tracks.size() || outputTrack==fromTrack || outputTrack==toTrack ||
           timeline.tracks[outputTrack].regions.size()>=4096) return -1;
        timeline.tracks[fromTrack].at(fromClip) @=> MediaTimelineRegion left;
        timeline.tracks[toTrack].at(toClip) @=> MediaTimelineRegion right;
        if(left==null || right==null || left==right) return -1;
        Math.max(left.start,right.start)$int=>int position;
        (Math.min(left.start+left.length,right.start+right.length)$int)-position=>int count;
        transition(timeline,left.source,right.source,mask,left.offset+position-left.start,
                   right.offset+position-right.start,0,count,kind,angle,feather)=>int asset;
        return placeTransition(timeline,outputTrack,position,asset);
    }

    fun static int normalized(VideoTimeline timeline, RasterImage source, RasterImage result) {
        return source!=null && result.copyFrom(source,0) && result.resize(timeline.width,timeline.height);
    }

    // Render a source over a solid color as an independent fade asset.
    fun static int fade(VideoTimeline timeline, int source, int first, int count, int rgb, int fadeIn) {
        if(!VideoTimelineRetime.valid(timeline,source) || count<2 || count>256 ||
           first<0 || first>timeline.sources[source].length-count ||
           timeline.width*timeline.height*count>16777216 ||
           rgb<0 || rgb>0xffffff || (fadeIn!=0 && fadeIn!=1)) return -1;
        RasterImage solid;
        if(!solid.create(timeline.width,timeline.height) ||
           !solid.fill((rgb>>16)&255,(rgb>>8)&255,rgb&255,255)) return -1;
        VideoTimelineSource output;
        for(0=>int i;i<count;i++) {
            RasterImage image, frame;
            if(!normalized(timeline,VideoTimelineRetime.sample(timeline,source,first+i),image) ||
               !VideoFrameComposite.transition(solid,image,null,0,
                   (fadeIn?i:count-1-i)$float/(count-1),0,0,frame)) return -1;
            output.frames << frame;
        }
        count=>output.length;
        return timeline.addSource(output);
    }

    // The relationship uses explicit track/source IDs and leaves other tracks intact.
    fun static int placeTransition(VideoTimeline timeline, int outputTrack, int position, int asset) {
        if(!VideoTimelineRetime.valid(timeline,asset)) return -1;
        return timeline.place(outputTrack,asset,0,position,timeline.sources[asset].length);
    }
}

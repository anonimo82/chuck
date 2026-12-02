@import "./VideoTimelineExport.ck";

public class VideoTimelineBatch {
    // Return the number of completed outputs. Keep prior successful outputs on failure.
    fun static int movies(VideoTimeline timeline, int starts[], int counts[],
                          AudioBuffer audio, string destinations[]) {
        if(starts==null || counts==null || destinations==null ||
           starts.size()!=counts.size() || starts.size()!=destinations.size()) return 0;
        for(0=>int i;i<starts.size();i++)
            if(!VideoTimelineExport.validRange(timeline,starts[i],counts[i])) return 0;
        for(0=>int i;i<starts.size();i++)
            if(!VideoTimelineExport.movie(timeline,starts[i],counts[i],audio,destinations[i])) return i;
        return starts.size();
    }

    fun static int transcode(string sources[], string destinations[], int width, int height,
                             string codec, int quality, int kbps, int threads, int twoPass) {
        if(sources==null || destinations==null || sources.size()!=destinations.size()) return 0;
        for(0=>int i;i<sources.size();i++)
            if(!VideoIO.transcodeControlled(sources[i],destinations[i],width,height,
                                            codec,quality,kbps,threads,twoPass)) return i;
        return sources.size();
    }
}

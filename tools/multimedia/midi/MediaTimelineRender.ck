@import "./MediaTimelineSession.ck";
@import "../audio/AudioWaveClip.ck";

public class MediaTimelineRender {
    // Higher priority is painted last. Full opacity replaces lower layers.
    fun static int audioTrack(MediaTimelineSession session, int trackIndex, AudioBuffer result) {
        if(session==null || result==null || trackIndex<0 || trackIndex>=session.tracks.size()) return 0;
        session.tracks[trackIndex] @=> MediaTimelineTrack track;
        if(track==null || track.midi || track.channels<1 || track.channels>8 ||
           track.selected()==null) return 0;
        track.selected() @=> MediaTimelinePlaylist playlist;
        if(playlist.regions.size()>4096) return 0;
        int order[0];
        0=>int frames;
        for(0=>int index; index<playlist.regions.size(); index++) {
            playlist.at(index) @=> MediaTimelineRegion region;
            if(region==null || region.source<0 || region.source>=session.audio.size() ||
               region.start<0 || region.length<1 || region.offset<0 ||
               region.start>33554432/track.channels-region.length ||
               region.priority< -1000000 || region.priority>1000000 ||
               !(region.gain>=0.0 && region.gain<=16.0 && region.opacity>=0.0 && region.opacity<=1.0) ||
               region.fadeIn<0 || region.fadeOut<0) return 0;
            session.audio[region.source] @=> AudioBuffer input;
            if(input==null || input==result || !input.loaded() || input.sampleRate()!=session.rate ||
               input.channels()!=track.channels || region.offset>input.frames()-region.length) return 0;
            Math.max(frames,region.start+region.length) $ int=>frames;
            order << ((region.priority+1000000)*4096+index);
        }
        if(frames<1) return 0;
        order.sort();
        float output[frames*track.channels];
        for(auto key : order) {
            playlist.at(key%4096) @=> MediaTimelineRegion region;
            session.audio[region.source] @=> AudioBuffer input;
            for(0=>int frame; frame<region.length; frame++) {
                region.gain=>float gain;
                if(region.envelope.count()>0) {
                    region.envelope.valueAt(frame $ float/session.rate)=>float level;
                    if(!(level>=0.0 && level<=16.0)) return 0;
                    level *=> gain;
                }
                if(region.fadeIn>0) Math.min(1.0,frame $ float/region.fadeIn) *=> gain;
                if(region.fadeOut>0) Math.min(1.0,(region.length-1-frame) $ float/region.fadeOut) *=> gain;
                for(0=>int channel; channel<track.channels; channel++) {
                    (region.start+frame)*track.channels+channel=>int index;
                    output[index]*(1.0-region.opacity)+input.valueAt(region.offset+frame,channel)*gain
                        =>output[index];
                }
            }
        }
        for(0=>int i; i<output.size(); i++)
            Math.max(-1.0,Math.min(1.0,output[i]))=>output[i];
        return result.importSamples(session.rate,track.channels,output);
    }

    // Reverse/time/pitch create a new source and redirect just this region.
    fun static int transform(MediaTimelineSession session, int trackIndex, int regionIndex,
                             int reverse, float tempo, float pitch) {
        if(session==null || trackIndex<0 || trackIndex>=session.tracks.size() ||
           (reverse!=0 && reverse!=1)) return 0;
        session.tracks[trackIndex] @=> MediaTimelineTrack track;
        if(track==null || track.midi || track.selected()==null) return 0;
        track.selected().at(regionIndex) @=> MediaTimelineRegion region;
        if(region==null || region.source<0 || region.source>=session.audio.size()) return 0;
        AudioWaveClip clip;
        if(!clip.setRange(session.audio[region.source],region.offset,region.length,0,"")) return 0;
        if((reverse && !clip.audio.reverse()) || !clip.audio.timePitch(tempo,tempo,pitch,pitch) ||
           region.start>1000000000-clip.audio.frames()) return 0;
        session.addAudio(clip.audio)=>int source;
        if(source<0) return 0;
        return region.set(source,0,region.start,clip.audio.frames());
    }
}

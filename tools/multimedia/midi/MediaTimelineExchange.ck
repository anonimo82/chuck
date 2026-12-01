@import "./MediaTimelineRender.ck";
@import "../audio/AudioWaveFileExport.ck";

public class MediaTimelineExchange {
    fun static int importAudio(MediaTimelineSession session, string path, int resample) {
        if(session==null || path==null || session.rate<1 || (resample!=0 && resample!=1)) return -1;
        AudioBuffer source;
        if(!source.load(path)) return -1;
        if(source.sampleRate()!=session.rate && (!resample || !source.resample(session.rate))) return -1;
        return session.addAudio(source);
    }

    fun static int importMidi(MediaTimelineSession session, string path) {
        if(session==null || path==null) return -1;
        MidiSequence source;
        if(!source.load(path)) return -1;
        return session.addMidi(source);
    }

    fun static int exportMidi(MidiSequence source, int first, int length, string path) {
        if(source==null || path==null) return 0;
        MidiSequence clipped;
        return clipped.copyRangeFrom(source,first,length) && clipped.save(path);
    }

    // Audio bakes the region gain, fades and envelope. MIDI keeps MIDI events.
    fun static int exportRegion(MediaTimelineSession session, int trackIndex, int regionIndex,
                                 string path, AudioWaveFileExport options) {
        if(session==null || path==null || trackIndex<0 || trackIndex>=session.tracks.size()) return 0;
        session.tracks[trackIndex] @=> MediaTimelineTrack track;
        if(track==null || track.selected()==null) return 0;
        track.selected().at(regionIndex) @=> MediaTimelineRegion region;
        if(region==null || region.source<0) return 0;
        if(track.midi) {
            if(region.source>=session.sequences.size()) return 0;
            return exportMidi(session.sequences[region.source],region.offset,region.length,path);
        }
        if(options==null || region.source>=session.audio.size()) return 0;
        MediaTimelineSession view;
        if(!view.create(session.rate,session.outputChannels,session.division,session.tempo) ||
           view.addTrack(track.channels,0)<0) return 0;
        region.duplicate() @=> MediaTimelineRegion copy;
        if(copy==null || !copy.set(0,region.offset,0,region.length)) return 0;
        view.audio << session.audio[region.source];
        view.tracks[0].selected().regions << copy;
        AudioBuffer rendered;
        return MediaTimelineRender.audioTrack(view,0,rendered) &&
               options.write(rendered,0,rendered.frames(),path);
    }
}

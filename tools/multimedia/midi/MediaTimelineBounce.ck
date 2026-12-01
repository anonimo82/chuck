@import "./MediaTimelineRender.ck";
@import "./MediaMusicalTime.ck";
@import "../audio/AudioWavePlayback.ck";

public class MediaTimelineBounce {
    fun static int midiTrack(MediaTimelineSession session, int trackIndex,
                             MediaMusicalTime map, AudioBuffer result) {
        if(session==null || map==null || result==null || map.ppq!=session.division ||
           map.tempos.size()<1 || map.tempos.size()>4096 || trackIndex<0 ||
           trackIndex>=session.tracks.size() || session.rate<8000 || session.rate>96000) return 0;
        for(auto asset : session.audio) if(asset==result) return 0;
        session.tracks[trackIndex] @=> MediaTimelineTrack track;
        if(track==null || !track.midi || track.selected()==null) return 0;
        track.selected() @=> MediaTimelinePlaylist playlist;
        int tempos[0], starts[0], ends[0];
        for(auto entry : map.tempos)
            tempos << (entry.x $ int) << (Math.round(entry.z*1000000.0*map.ppq) $ int);
        0=>int frames;
        for(auto region : playlist.regions) {
            if(region==null || region.source<0 || region.source>=session.sequences.size() ||
               region.start<0 || region.offset<0 || region.length<1 ||
               region.length>268435455-Math.max(region.start,region.offset) ||
               !(region.gain>=0 && region.gain<=16)) return 0;
            session.sequences[region.source] @=> MidiSequence sequence;
            if(sequence==null || sequence.ticksPerQuarter()!=map.ppq ||
               region.offset>session.midiLength(sequence)-region.length) return 0;
            Math.round(map.unitsAt(region.start,session.rate)) $ int=>int begin;
            Math.round(map.unitsAt(region.start+region.length,session.rate)) $ int=>int end;
            if(begin<0 || end<=begin || end>33554432) return 0;
            starts << begin;
            ends << end;
            Math.max(frames,end) $ int=>frames;
        }
        if(frames<1) return 0;
        float pcm[frames];
        0=>int work;
        for(0=>int i; i<starts.size(); i++) {
            playlist.at(i) @=> MediaTimelineRegion region;
            ends[i]-starts[i]=>int count;
            count +=> work;
            if(work>33554432) return 0;
            float samples[count];
            if(!session.sequences[region.source].renderRegion(session.rate,region.offset,
                region.length,region.start,tempos,samples)) return 0;
            for(0=>int frame; frame<count; frame++)
                samples[frame]*region.gain +=> pcm[starts[i]+frame];
        }
        for(0=>int i; i<pcm.size(); i++) Math.max(-1.0,Math.min(1.0,pcm[i]))=>pcm[i];
        return result.importSamples(session.rate,1,pcm);
    }

    // Selected tracks share a sample clock. Mono feeds each output channel.
    fun static int mix(MediaTimelineSession session, int indices[], MediaMusicalTime map, AudioBuffer result) {
        if(session==null || indices==null || result==null || indices.size()<1 ||
           indices.size()>64 || session.outputChannels<1 || session.outputChannels>8) return 0;
        for(auto asset : session.audio) if(asset==result) return 0;
        int used[session.tracks.size()];
        AudioBuffer @ tracks[0];
        int samples, frames;
        for(auto index : indices) {
            if(index<0 || index>=session.tracks.size() || used[index] ||
               session.tracks[index]==null) return 0;
            1=>used[index];
            AudioBuffer wave;
            if(session.tracks[index].midi) {
                if(!midiTrack(session,index,map,wave)) return 0;
            } else if(!MediaTimelineRender.audioTrack(session,index,wave)) return 0;
            if(wave.channels()!=1 && wave.channels()!=session.outputChannels) return 0;
            wave.frames()*wave.channels() +=> samples;
            if(samples>33554432) return 0;
            Math.max(frames,wave.frames()) $ int=>frames;
            tracks << wave;
        }
        session.outputChannels=>int channels;
        if(frames>33554432/channels) return 0;
        float pcm[frames*channels];
        for(auto wave : tracks) {
            for(0=>int frame; frame<wave.frames(); frame++)
                for(0=>int channel; channel<channels; channel++)
                    wave.valueAt(frame,(wave.channels()==1 ? 0 : channel)) +=> pcm[frame*channels+channel];
        }
        for(0=>int i; i<pcm.size(); i++) Math.max(-1.0,Math.min(1.0,pcm[i]))=>pcm[i];
        return result.importSamples(session.rate,channels,pcm);
    }

    fun static int play(MediaTimelineSession session, int indices[], MediaMusicalTime map,
                        time start, UGen sinks[]) {
        if(start<now) return 0;
        AudioBuffer wave;
        if(!mix(session,indices,map,wave)) return 0;
        start=>now;
        return AudioWavePlayback.play(wave,0,wave.frames(),1.0,1,-1,sinks);
    }
}

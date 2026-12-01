@import "./MediaTimelineSession.ck";
@import "../audio/AudioWaveRecording.ck";

public class MediaTimelineTakes {
    // Capture one shared frame clock and distribute consecutive channels to tracks.
    fun static int punch(MediaTimelineSession session, int tracks[], UGen sources[],
                         time begin, time end, int position, float threshold,
                         int waitFrames, Event trigger, int alternative) {
        if(session==null || sources==null || begin<now || end<=begin ||
           session.rate!=((second/samp) $ int)) return 0;
        if(trigger!=null) {
            trigger=>now;
            if(now>begin) now=>begin;
        }
        ((end-begin)/samp) $ int=>int frames;
        if(frames<1 || waitFrames<0 || waitFrames>=frames) return 0;
        AudioBuffer take;
        if(!AudioWaveRecording.capture(sources,begin,frames-waitFrames,threshold,waitFrames,take))
            return 0;
        return placeAudio(session,tracks,take,position,alternative);
    }

    fun static int placeAudio(MediaTimelineSession session, int tracks[], AudioBuffer take,
                              int position, int alternative) {
        if(session==null || tracks==null || tracks.size()<1 || tracks.size()>8 ||
           take==null || !take.loaded() || take.sampleRate()!=session.rate ||
           position<0 || position>1000000000-take.frames() ||
           (alternative!=0 && alternative!=1) || session.audio.size()+tracks.size()>256) return 0;
        int used[session.tracks.size()];
        int channels;
        for(auto index : tracks) {
            if(index<0 || index>=session.tracks.size() || used[index]) return 0;
            session.tracks[index] @=> MediaTimelineTrack track;
            if(track==null || track.midi || track.channels<1 || track.channels>8 ||
               track.selected()==null || (alternative && track.playlists.size()>=256) ||
               (!alternative && track.selected().regions.size()>=4096)) return 0;
            1=>used[index];
            track.channels +=> channels;
        }
        if(channels!=take.channels()) return 0;
        AudioBuffer @ planned[0];
        0=>int offset;
        for(auto index : tracks) {
            session.tracks[index].channels=>int width;
            float samples[take.frames()*width];
            for(0=>int frame; frame<take.frames(); frame++)
                for(0=>int channel; channel<width; channel++)
                    take.sampleAt(frame,offset+channel)=>samples[frame*width+channel];
            AudioBuffer audio;
            if(!audio.importSamples(take.sampleRate(),width,samples)) return 0;
            planned << audio;
            width +=> offset;
        }
        for(0=>int i; i<tracks.size(); i++) {
            session.tracks[tracks[i]] @=> MediaTimelineTrack track;
            if(alternative) {
                MediaTimelinePlaylist playlist;
                track.playlists << playlist;
                track.select(track.playlists.size()-1);
            }
            session.audio << planned[i];
            track.selected().add(session.audio.size()-1,0,position,take.frames());
        }
        return 1;
    }

    fun static int cycle(MediaTimelineSession session, int tracks[], UGen sources[],
                         time begin, int frames, int repeats, int position) {
        if(frames<1 || frames>33554432 || repeats<1 || repeats>64) return 0;
        for(0=>int take; take<repeats; take++) {
            begin+(take*frames)::samp=>time start;
            if(!punch(session,tracks,sources,start,start+frames::samp,position,0.0,0,null,1))
                return 0;
        }
        return 1;
    }

    fun static int placeMidi(MediaTimelineSession session, int trackIndex, MidiCapture take,
                             int position, int ticks, int alternative) {
        if(session==null || take==null || trackIndex<0 || trackIndex>=session.tracks.size() ||
           ticks<1 || position<0 || position>1000000000-ticks ||
           (alternative!=0 && alternative!=1)) return 0;
        session.tracks[trackIndex] @=> MediaTimelineTrack track;
        if(track==null || !track.midi || track.selected()==null ||
           (alternative && track.playlists.size()>=256) ||
           (!alternative && track.selected().regions.size()>=4096)) return 0;
        MidiSequence sequence;
        if(!take.exportTo(sequence,ticks)) return 0;
        session.addMidi(sequence)=>int source;
        if(source<0) return 0;
        if(alternative) {
            MediaTimelinePlaylist playlist;
            track.playlists << playlist;
            track.select(track.playlists.size()-1);
        }
        return track.selected().add(source,0,position,ticks)>=0;
    }

    fun static int punchMidi(MediaTimelineSession session, int trackIndex, MidiIn input,
                             time begin, time end, int position, int alternative) {
        if(session==null || input==null || begin<now || end<=begin) return 0;
        Math.round((end-begin)/second*session.division*session.tempo/60.0) $ int=>int ticks;
        MidiCapture take;
        if(ticks<1 || !take.create(session.division,session.tempo)) return 0;
        MidiMsg message;
        while(now<begin) {
            while(input.recv(message)) {}
            Math.min((begin-now)/samp,32.0)::samp=>now;
        }
        while(now<end) {
            while(input.recv(message))
                if(message.data1>=0x80 && message.data1<=0xef &&
                   !take.appendMessage((now-begin)/second,message.data1,message.data2,message.data3))
                    return 0;
            Math.min((end-now)/samp,32.0)::samp=>now;
        }
        return placeMidi(session,trackIndex,take,position,ticks,alternative);
    }

    // Each selection record: playlist, region, offset, length, destination position.
    fun static int comp(MediaTimelineTrack track, int selections[]) {
        if(track==null || selections==null || selections.size()<5 || selections.size()%5 ||
           selections.size()>20480 || track.playlists.size()>=256) return -1;
        MediaTimelinePlaylist assembled;
        for(0=>int i; i<selections.size(); 5 +=> i) {
            selections[i]=>int playlist;
            if(playlist<0 || playlist>=track.playlists.size() || track.playlists[playlist]==null) return -1;
            track.playlists[playlist].at(selections[i+1]) @=> MediaTimelineRegion region;
            selections[i+2]=>int offset;
            selections[i+3]=>int length;
            if(region==null || offset<0 || length<1 || offset>region.length-length) return -1;
            region.duplicate() @=> MediaTimelineRegion part;
            if(part==null || !part.set(region.source,region.offset+offset,selections[i+4],length)) return -1;
            assembled.regions << part;
        }
        track.playlists << assembled;
        return track.playlists.size()-1;
    }
}

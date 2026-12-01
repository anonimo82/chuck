@import "./MediaTimelineSession.ck";
@import "./MediaMusicalTime.ck";
@import "../audio/AudioWavePlayback.ck";
@import "../audio/AudioWaveClip.ck";
@import "./MediaMidiEndpoint.ck";

public class MediaClipCue {
    MediaTimelineSession @ session;
    int trackIndex;
    int source;
    int offset;
    int length;
    int ticks;
    int generation;
    int active;
    Gain @ gates[0];
    int notes[2048];
    MediaMidiEndpoint @ endpoint;

    fun int bind(MediaTimelineSession owner, int track, int asset, int first, int frames, int durationTicks) {
        if(active || owner==null || track<0 || track>=owner.tracks.size() ||
           asset<0 || first<0 || frames<1 || durationTicks<1 || durationTicks>268435455) return 0;
        owner.tracks[track] @=> MediaTimelineTrack route;
        if(route.midi) {
            if(asset>=owner.sequences.size() || first>owner.midiLength(owner.sequences[asset])-frames ||
               durationTicks!=frames) return 0;
        } else {
            if(asset>=owner.audio.size() || route.channels!=owner.audio[asset].channels() ||
               first>owner.audio[asset].frames()-frames) return 0;
        }
        owner @=> session;
        track=>trackIndex;
        asset=>source;
        first=>offset;
        frames=>length;
        durationTicks=>ticks;
        return 1;
    }

    fun int available() {
        if(session==null || trackIndex<0 || trackIndex>=session.tracks.size() ||
           source<0 || offset<0 || length<1 || ticks<1) return 0;
        session.tracks[trackIndex] @=> MediaTimelineTrack route;
        if(route==null) return 0;
        if(route.midi) return source<session.sequences.size() &&
           session.sequences[source]!=null && ticks==length &&
           session.sequences[source].ticksPerQuarter()==session.division &&
           offset<=session.midiLength(session.sequences[source])-length;
        return source<session.audio.size() && session.audio[source]!=null &&
           session.audio[source].sampleRate()==session.rate &&
           session.audio[source].channels()==route.channels &&
           offset<=session.audio[source].frames()-length;
    }

    fun int audioAt(MediaMusicalTime map, float tick, AudioWaveClip result) {
        if(!available() || map==null || result==null || session.tracks[trackIndex].midi ||
           map.ppq!=session.division || map.secondsAt(tick)<0 || map.secondsAt(tick+ticks)<0) return 0;
        Math.round(map.unitsAt(tick+ticks,session.rate))-Math.round(map.unitsAt(tick,session.rate))=>float frames;
        AudioWaveClip staged;
        if(frames<1 || !staged.setRange(session.audio[source],offset,length,0,"")) return 0;
        length/frames=>float speed;
        if(speed!=1.0 && !staged.audio.timePitch(speed,speed,1.0,1.0)) return 0;
        if(!result.audio.copyFrom(staged.audio)) return 0;
        0=>result.start;
        ""=>result.label;
        return 1;
    }

    // Write a single cue to the linear playlist at its launch position.
    fun int place(MediaMusicalTime map, float tick) {
        if(!available() || map==null || map.ppq!=session.division ||
           map.secondsAt(tick)<0 || map.secondsAt(tick+ticks)<0) return -1;
        session.tracks[trackIndex] @=> MediaTimelineTrack track;
        track.selected() @=> MediaTimelinePlaylist playlist;
        if(playlist==null || playlist.regions.size()>=4096) return -1;
        if(track.midi) return session.addRegion(trackIndex,source,offset,Math.round(tick) $ int,length);
        AudioWaveClip clip;
        Math.round(map.unitsAt(tick,session.rate)) $ int=>int start;
        if(start>1000000000 || !audioAt(map,tick,clip) || start>1000000000-clip.audio.frames()) return -1;
        if(session.audio.size()>=256) return -1;
        session.addAudio(clip.audio)=>int asset;
        if(asset<0) return -1;
        return session.addRegion(trackIndex,asset,0,start,clip.audio.frames());
    }

    fun int playAudio(MediaMusicalTime map, float tick, time start, UGen sinks[]) {
        if(start<now || active || sinks==null) return 0;
        AudioWaveClip clip;
        if(!audioAt(map,tick,clip) || sinks.size()!=clip.audio.channels()) return 0;
        for(auto sink : sinks) if(sink==null) return 0;
        1=>active;
        generation=>int token;
        start=>now;
        if(token!=generation) { 0=>active; return 0; }
        UGen @ targets[0];
        for(auto sink : sinks) {
            Gain gate=>sink;
            gates << gate;
            targets << gate;
        }
        AudioWavePlayback.play(clip.audio,0,clip.audio.frames(),1.0,1,-1,targets)=>int ok;
        for(0=>int i; i<gates.size(); i++) gates[i] =< sinks[i];
        gates.clear();
        0=>active;
        return ok && token==generation;
    }

    fun int playMidi(MediaMusicalTime map, float tick, time start, MediaMidiEndpoint sink) {
        if(start<now || active || !available() || map==null || sink==null ||
           map.ppq!=session.division || !session.tracks[trackIndex].midi ||
           map.secondsAt(tick)<0 || map.secondsAt(tick+ticks)<0) return 0;
        MidiSequence sequence;
        if(!sequence.copyFrom(session.sequences[source])) return 0;
        1=>active;
        generation=>int token;
        sink @=> endpoint;
        int indices[sequence.tracks()];
        map.secondsAt(tick)=>float begin;
        1=>int ok;
        while(token==generation && ok) {
            -1=>int best;
            offset+length=>int eventTick;
            for(0=>int track; track<indices.size(); track++) {
                while(indices[track]<sequence.events(track) &&
                      sequence.tickAt(track,indices[track])<offset) indices[track]++;
                if(indices[track]>=sequence.events(track)) continue;
                sequence.tickAt(track,indices[track])=>int candidate;
                if(candidate<eventTick) {
                    track=>best;
                    candidate=>eventTick;
                }
            }
            if(best<0) break;
            indices[best]++=>int index;
            sequence.byteAt(best,index,0)=>int status;
            if(status<0x80 || status>=0xf0 || sequence.sizeAt(best,index)<2) continue;
            sequence.byteAt(best,index,1)=>int data;
            Math.max(0,sequence.byteAt(best,index,2)) $ int=>int value;
            if(data<0 || data>127 || value>127) continue;
            (status&15)*128+data=>int key;
            status&0xf0=>int kind;
            (kind==0x80 || (kind==0x90 && value==0))=>int release;
            start+(map.secondsAt(tick+eventTick-offset)-begin)::second=>time at;
            if(at>now) at=>now;
            if(token!=generation) break;
            if(!release || notes[key]) {
                MidiMsg message;
                status=>message.data1;
                data=>message.data2;
                value=>message.data3;
                sink.receive(message)=>ok;
                if(ok && release) notes[key]--;
                else if(ok && kind==0x90) notes[key]++;
            }
        }
        start+(map.secondsAt(tick+ticks)-begin)::second=>time end;
        if(token==generation && ok && end>now) end=>now;
        releaseNotes();
        null @=> endpoint;
        0=>active;
        return ok && token==generation;
    }

    fun void releaseNotes() {
        if(endpoint==null) return;
        for(0=>int key; key<notes.size(); key++) {
            while(notes[key]>0) {
                MidiMsg message;
                0x80|(key/128)=>message.data1;
                key%128=>message.data2;
                endpoint.receive(message);
                notes[key]--;
            }
        }
    }

    fun void stop() {
        generation++;
        for(auto gate : gates) 0.0=>gate.gain;
        releaseNotes();
    }
}

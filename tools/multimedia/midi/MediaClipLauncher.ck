@import "./MediaClipCue.ck";

public class MediaClipLauncher {
    // Grid: 0 immediate, 1 beat in meter, 2 bar, 3 fractional beat.
    fun static float launchTick(MediaMusicalTime map, float requestedSeconds, int grid, int subdivisions) {
        if(map==null || grid<0 || grid>3 || subdivisions<1 || subdivisions>32) return -1.0;
        map.tickAtSeconds(requestedSeconds)=>float tick;
        if(tick<0 || grid==0) return tick;
        map.barAt(tick)=>vec2 position;
        position.x $ int=>int bar;
        if(grid==2) return map.tickAtBar(bar+(position.y>0.000000001),0);
        (grid==3 ? subdivisions : 1)=>int divisions;
        Math.ceil(position.y*divisions-0.000000001)/divisions=>float beat;
        map.tickAtBar(bar,beat)=>float boundary;
        if(boundary<0) return map.tickAtBar(bar+1,0);
        return boundary;
    }

    // Pick a follow target with a supplied [0,1) draw for repeatable scheduling.
    // A target of -1 stops. A single target with positive weight chains directly.
    fun static int follow(int targets[], float weights[], float draw) {
        if(targets==null || weights==null || targets.size()!=weights.size() ||
           targets.size()<1 || targets.size()>256 || !(draw>=0 && draw<1)) return -1;
        float sum;
        -1=>int selected;
        for(0=>int i; i<targets.size(); i++) {
            if(targets[i]< -1 || !(weights[i]>=0 && weights[i]<=1000000)) return -1;
            weights[i] +=> sum;
        }
        if(sum<=0) return -1;
        draw*sum=>float remaining;
        for(0=>int i; i<targets.size(); i++) {
            if(weights[i]>0) targets[i]=>selected;
            weights[i] -=> remaining;
            if(remaining<0) return targets[i];
        }
        return selected;
    }

    // Run a mixed audio/MIDI scene at one absolute time.
    fun static int playScene(MediaClipCue cues[], MediaMusicalTime map, float tick, time start,
                             UGen audioSinks[][], MediaMidiEndpoint midiSinks[]) {
        if(cues==null || cues.size()<1 || cues.size()>64 || map==null || start<now ||
           audioSinks==null || midiSinks==null || audioSinks.size()!=cues.size() ||
           midiSinks.size()!=cues.size() || map.secondsAt(tick)<0) return 0;
        for(0=>int i; i<cues.size(); i++) {
            cues[i] @=> MediaClipCue cue;
            if(cue==null || !cue.available() || cue.active || cue.session.division!=map.ppq ||
               map.secondsAt(tick+cue.ticks)<0) return 0;
            for(0=>int j; j<i; j++) if(cue==cues[j]) return 0;
            if(cue.session.tracks[cue.trackIndex].midi) {
                if(midiSinks[i]==null) return 0;
            } else {
                if(audioSinks[i]==null ||
                   audioSinks[i].size()!=cue.session.tracks[cue.trackIndex].channels) return 0;
                for(auto sink : audioSinks[i]) if(sink==null) return 0;
            }
        }
        Event finished;
        int results[cues.size()];
        int remaining[1];
        cues.size()=>remaining[0];
        for(0=>int i; i<cues.size(); i++) {
            if(cues[i].session.tracks[cues[i].trackIndex].midi)
                spork ~ runMidi(cues[i],map,tick,start,midiSinks[i],results,i,remaining,finished);
            else spork ~ runAudio(cues[i],map,tick,start,audioSinks[i],results,i,remaining,finished);
        }
        while(remaining[0]>0) finished=>now;
        for(auto result : results) if(!result) return 0;
        return 1;
    }

    fun static void runMidi(MediaClipCue cue, MediaMusicalTime map, float tick, time start,
                            MediaMidiEndpoint sink, int results[], int index, int remaining[], Event finished) {
        cue.playMidi(map,tick,start,sink)=>results[index];
        remaining[0]--;
        finished.broadcast();
    }

    fun static void runAudio(MediaClipCue cue, MediaMusicalTime map, float tick, time start,
                             UGen sinks[], int results[], int index, int remaining[], Event finished) {
        cue.playAudio(map,tick,start,sinks)=>results[index];
        remaining[0]--;
        finished.broadcast();
    }

    // Render a bounded chain with a repeat count and a weighted transition per slot.
    // The final weight in each row selects stop. Draws are supplied by the caller.
    fun static int placeFollow(MediaClipCue slots[], MediaMusicalTime map, float tick, int first,
                               int repeats[], float weights[][], float draws[]) {
        if(slots==null || slots.size()<1 || slots.size()>64 || map==null ||
           first<0 || first>=slots.size() || repeats==null || weights==null || draws==null ||
           repeats.size()!=slots.size() || weights.size()!=slots.size() ||
           draws.size()<1 || draws.size()>1024) return 0;
        int targets[slots.size()+1];
        for(0=>int i; i<slots.size(); i++) {
            if(slots[i]==null || repeats[i]<1 || repeats[i]>1024 ||
               weights[i]==null || weights[i].size()!=targets.size()) return 0;
            for(auto weight : weights[i]) if(!(weight>=0 && weight<=1000000)) return 0;
            i=>targets[i];
        }
        -1=>targets[slots.size()];
        for(auto draw : draws) if(!(draw>=0 && draw<1)) return 0;
        first=>int index;
        MediaClipCue @ plan[0];
        float positions[0];
        for(auto draw : draws) {
            if(plan.size()+repeats[index]>4096) return 0;
            repeat(repeats[index]) {
                plan << slots[index];
                positions << tick;
                slots[index].ticks +=> tick;
            }
            follow(targets,weights[index],draw)=>index;
            if(index<0) break;
        }
        return placeBatch(plan,map,positions);
    }

    // Scene placement shares a launch tick and repeats each cue independently.
    fun static int placeScene(MediaClipCue cues[], MediaMusicalTime map, float tick, int repeats) {
        if(cues==null || cues.size()<1 || cues.size()>64 || map==null || repeats<1 ||
           repeats>1024 || cues.size()*repeats>4096) return 0;
        MediaClipCue @ plan[0];
        float positions[0];
        for(0=>int r; r<repeats; r++) {
            for(auto cue : cues) {
                if(cue==null) return 0;
                plan << cue;
                positions << tick+r*cue.ticks;
            }
        }
        return placeBatch(plan,map,positions);
    }

    fun static int placeBatch(MediaClipCue cues[], MediaMusicalTime map, float positions[]) {
        if(cues==null || positions==null || map==null || cues.size()<1 ||
           cues.size()>4096 || positions.size()!=cues.size() ||
           cues[0]==null || cues[0].session==null) return 0;
        cues[0].session @=> MediaTimelineSession session;
        session.audio.size()=>int assets;
        int sizes[session.tracks.size()];
        MediaTimelinePlaylist @ playlists[session.tracks.size()];
        for(auto cue : cues) {
            if(cue==null || cue.session!=session || cue.trackIndex<0 ||
               cue.trackIndex>=session.tracks.size()) return 0;
            session.tracks[cue.trackIndex].selected() @=> playlists[cue.trackIndex];
            if(playlists[cue.trackIndex]==null) return 0;
            playlists[cue.trackIndex].regions.size()=>sizes[cue.trackIndex];
        }
        for(0=>int i; i<cues.size(); i++) {
            if(cues[i].place(map,positions[i])>=0) continue;
            while(session.audio.size()>assets) session.audio.popBack();
            for(0=>int track; track<playlists.size(); track++)
                if(playlists[track]!=null)
                    while(playlists[track].regions.size()>sizes[track]) playlists[track].regions.popBack();
            return 0;
        }
        return 1;
    }
}

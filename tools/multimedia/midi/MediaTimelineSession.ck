@import "AudioIO";
@import "MidiFileIO";
@import "./MediaTimelineTrack.ck";

public class MediaTimelineSession {
    int rate;
    int outputChannels;
    int division;
    float tempo;
    AudioBuffer @ audio[0];
    MidiSequence @ sequences[0];
    MediaTimelineTrack @ tracks[0];

    fun int create(int sampleRate, int channels, int ppq, float bpm) {
        if(sampleRate<1 || sampleRate>384000 || channels<1 || channels>8 ||
           ppq<1 || ppq>32767 || !(bpm>=4.0 && bpm<=1000.0)) return 0;
        audio.clear();
        sequences.clear();
        tracks.clear();
        sampleRate=>rate;
        channels=>outputChannels;
        ppq=>division;
        bpm=>tempo;
        return 1;
    }

    fun int addAudio(AudioBuffer input) {
        if(rate<1 || input==null || !input.loaded() || input.sampleRate()!=rate ||
           audio.size()>=256) return -1;
        AudioBuffer copy;
        if(!copy.copyFrom(input)) return -1;
        audio << copy;
        return audio.size()-1;
    }

    fun int addMidi(MidiSequence input) {
        if(division<1 || input==null || !input.loaded() || input.ticksPerQuarter()!=division ||
           sequences.size()>=256) return -1;
        MidiSequence copy;
        if(!copy.copyFrom(input)) return -1;
        sequences << copy;
        return sequences.size()-1;
    }

    fun int addTrack(int channels, int midi) {
        if(rate<1 || tracks.size()>=256 || (midi!=0 && midi!=1) ||
           (midi==0 && (channels<1 || channels>8)) || (midi==1 && channels!=0)) return -1;
        MediaTimelineTrack track;
        channels=>track.channels;
        midi=>track.midi;
        MediaTimelinePlaylist playlist;
        track.playlists << playlist;
        tracks << track;
        return tracks.size()-1;
    }

    fun int midiLength(MidiSequence sequence) {
        0=>int length;
        for(0=>int track; track<sequence.tracks(); track++) {
            sequence.events(track)=>int count;
            if(count>0) Math.max(length,sequence.tickAt(track,count-1)) $ int=>length;
        }
        return length;
    }

    // Audio ranges use frames, MIDI ranges use ticks at the session's PPQ.
    fun int addRegion(int trackIndex, int source, int offset, int start, int length) {
        if(trackIndex<0 || trackIndex>=tracks.size() || source<0 ||
           offset<0 || length<1) return -1;
        tracks[trackIndex] @=> MediaTimelineTrack track;
        track.selected() @=> MediaTimelinePlaylist playlist;
        if(playlist==null) return -1;
        if(track.midi) {
            if(source>=sequences.size() || offset>midiLength(sequences[source])-length) return -1;
        } else {
            if(source>=audio.size() || audio[source].channels()!=track.channels ||
               offset>audio[source].frames()-length) return -1;
        }
        return playlist.add(source,offset,start,length);
    }

    // Channel -1 preserves all channels. Linked copies share the source ID.
    fun int duplicateMidiRegion(int trackIndex, int regionIndex, int start, int independent, int channel) {
        if(trackIndex<0 || trackIndex>=tracks.size() || !tracks[trackIndex].midi ||
           (independent!=0 && independent!=1) || channel< -1 || channel>15 ||
           (channel>=0 && !independent)) return -1;
        tracks[trackIndex].selected() @=> MediaTimelinePlaylist playlist;
        if(playlist==null || playlist.regions.size()>=4096) return -1;
        playlist.at(regionIndex) @=> MediaTimelineRegion original;
        if(original==null || original.source<0 || original.source>=sequences.size()) return -1;
        original.duplicate() @=> MediaTimelineRegion copy;
        if(copy==null || !copy.set(original.source,original.offset,start,original.length)) return -1;
        if(independent) {
            if(sequences.size()>=256) return -1;
            MidiSequence asset;
            if(channel<0) {
                if(!asset.copyFrom(sequences[original.source])) return -1;
            } else if(!asset.copyChannelFrom(sequences[original.source],channel)) return -1;
            sequences.size()=>copy.source;
            sequences << asset;
        }
        playlist.regions << copy;
        return playlist.regions.size()-1;
    }

    fun MediaTimelineSession duplicate() {
        MediaTimelineSession copy;
        if(!copy.create(rate,outputChannels,division,tempo)) return null;
        for(auto source : audio) if(copy.addAudio(source)<0) return null;
        for(auto source : sequences) if(copy.addMidi(source)<0) return null;
        for(auto track : tracks) {
            track.duplicate() @=> MediaTimelineTrack duplicated;
            if(duplicated==null) return null;
            copy.tracks << duplicated;
        }
        return copy;
    }

    fun int restore(MediaTimelineSession snapshot) {
        if(snapshot==null) return 0;
        snapshot.duplicate() @=> MediaTimelineSession staged;
        if(staged==null) return 0;
        staged.rate=>rate;
        staged.outputChannels=>outputChannels;
        staged.division=>division;
        staged.tempo=>tempo;
        staged.audio @=> audio;
        staged.sequences @=> sequences;
        staged.tracks @=> tracks;
        return 1;
    }
}

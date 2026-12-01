@import "./AudioWaveTrack.ck";

public class AudioWaveProject {
    AudioWaveTrack @ tracks[0];
    int rate;

    fun int create(int sampleRate) {
        if(sampleRate<1 || sampleRate>384000) return 0;
        tracks.clear();
        sampleRate => rate;
        return 1;
    }

    fun AudioWaveTrack addTrack(int channels, int group) {
        if(rate<1 || (channels!=1 && channels!=2) || group<0 || tracks.size()>=256) return null;
        AudioWaveTrack track;
        rate => track.rate;
        channels => track.channels;
        group => track.group;
        tracks << track;
        return track;
    }

    fun int reorder(int from, int to) {
        if(from<0 || to<0 || from>=tracks.size() || to>=tracks.size()) return 0;
        tracks[from] @=> AudioWaveTrack selected;
        for(from => int i; i<to; i++) tracks[i+1] @=> tracks[i];
        for(from => int i; i>to; i--) tracks[i-1] @=> tracks[i];
        selected @=> tracks[to];
        return 1;
    }

    fun int[] selectGroup(int group) {
        int selected[0];
        if(group<0) return selected;
        for(0 => int i; i<tracks.size(); i++)
            if(tracks[i].group==group) selected << i;
        return selected;
    }

    fun AudioWaveProject duplicate() {
        AudioWaveProject copy;
        if(!copy.create(rate)) return null;
        for(auto track : tracks) {
            copy.addTrack(track.channels,track.group) @=> AudioWaveTrack target;
            if(target==null) return null;
            for(auto clip : track.clips)
                if(target.add(clip.audio,clip.start,clip.label)<0) return null;
        }
        return copy;
    }
}

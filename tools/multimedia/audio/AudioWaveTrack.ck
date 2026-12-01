@import "./AudioWaveClip.ck";

public class AudioWaveTrack {
    AudioWaveClip @ clips[0];
    int rate;
    int channels;
    int group;

    fun int add(AudioBuffer source, int frame, string name) {
        if(source==null || source.sampleRate()!=rate || source.channels()!=channels ||
           clips.size()>=4096) return -1;
        AudioWaveClip clip;
        if(!clip.setRange(source,0,source.frames(),frame,name)) return -1;
        clips << clip;
        return clips.size()-1;
    }

    fun AudioWaveClip at(int index) {
        if(index<0 || index>=clips.size()) return null;
        return clips[index];
    }

    fun int remove(int index) {
        if(at(index)==null) return 0;
        clips.erase(index);
        return 1;
    }

    // Split at a frame relative to the selected clip, retaining both positions.
    fun int split(int index, int frame) {
        at(index) @=> AudioWaveClip clip;
        if(clip==null || frame<1 || frame>=clip.audio.frames() || clips.size()>=4096) return 0;
        AudioWaveClip left, right;
        if(!left.setRange(clip.audio,0,frame,clip.start,clip.label) ||
           !right.setRange(clip.audio,frame,clip.audio.frames()-frame,clip.start+frame,clip.label))
            return 0;
        clips << right;
        for(clips.size()-1 => int i; i>index+1; i--) clips[i-1] @=> clips[i];
        right @=> clips[index+1];
        left @=> clips[index];
        return 1;
    }

    fun int join(int index) {
        at(index) @=> AudioWaveClip left;
        at(index+1) @=> AudioWaveClip right;
        if(left==null || right==null || right.start!=left.start+left.audio.frames() ||
           left.audio.sampleRate()!=right.audio.sampleRate() ||
           left.audio.channels()!=right.audio.channels() ||
           left.audio.gain()!=right.audio.gain() || left.audio.balance()!=right.audio.balance())
            return 0;
        AudioWaveClip joined;
        if(!joined.setRange(left.audio,0,left.audio.frames(),left.start,left.label) ||
           !joined.audio.appendSamples(AudioWaveClip.rawRange(right.audio,0,right.audio.frames())))
            return 0;
        joined @=> clips[index];
        clips.erase(index+1);
        return 1;
    }

    // Positions selected clips relative to an anchor with a fixed gap.
    fun int distribute(int indices[], int anchor, int gap) {
        if(indices==null || indices.size()<1 || indices.size()>clips.size() ||
           anchor<0 || anchor>1000000000 || gap<0 || gap>1000000000) return 0;
        int visited[clips.size()];
        int positions[indices.size()];
        anchor => int position;
        for(0 => int i; i<indices.size(); i++) {
            indices[i] => int index;
            at(index) @=> AudioWaveClip clip;
            if(clip==null || !clip.audio.loaded() || visited[index] ||
               position>1000000000-clip.audio.frames())
                return 0;
            1 => visited[index];
            position => positions[i];
            clip.audio.frames()+gap +=> position;
        }
        for(0 => int i; i<indices.size(); i++) clips[indices[i]].move(positions[i]);
        return 1;
    }

    fun int align(int index, int reference, int offset) {
        at(index) @=> AudioWaveClip clip;
        at(reference) @=> AudioWaveClip anchor;
        if(clip==null || anchor==null || offset< -1000000000 || offset>1000000000) return 0;
        return clip.move(anchor.start+offset);
    }

    // Half-open timeline interval. Clip indices follow the track order.
    fun int[] select(int first, int end) {
        int result[0];
        if(first<0 || end<=first || end>1000000000) return result;
        for(0 => int i; i<clips.size(); i++)
            if(clips[i].start<end && clips[i].start+clips[i].audio.frames()>first) result << i;
        return result;
    }
}

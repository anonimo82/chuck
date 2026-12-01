@import "AudioIO";

public class AudioWaveExport {
    fun static int samples(AudioBuffer audio, int first, int frames, string path) {
        if(audio==null || !audio.loaded() || path==null || first<0 || frames<1 ||
           first>audio.frames()-frames || frames>8388608/audio.channels()) return 0;
        float values[frames*audio.channels()];
        return audio.readSamples(first,values) && AudioIO.writeNumericTable(path,audio.channels(),values);
    }

    fun static int markers(int frames[], string path) {
        if(frames==null || path==null || frames.size()<1 || frames.size()>1000000) return 0;
        float values[frames.size()];
        for(0 => int i; i<frames.size(); i++) {
            if(frames[i]<0 || frames[i]>1000000000) return 0;
            frames[i] => values[i];
        }
        return AudioIO.writeNumericTable(path,1,values);
    }

    // Paired frame intervals, with exclusive end.
    fun static int intervals(int ranges[], string path) {
        if(ranges==null || path==null || ranges.size()<2 || ranges.size()%2 ||
           ranges.size()>2000000) return 0;
        float values[ranges.size()];
        for(0 => int i; i<ranges.size(); 2 +=> i) {
            if(ranges[i]<0 || ranges[i+1]<=ranges[i] || ranges[i+1]>1000000000) return 0;
            ranges[i] => values[i];
            ranges[i+1] => values[i+1];
        }
        return AudioIO.writeNumericTable(path,2,values);
    }
}

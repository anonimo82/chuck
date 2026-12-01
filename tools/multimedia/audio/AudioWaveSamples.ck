@import "AudioIO";

public class AudioWaveSamples {
    // Inclusive FFT bins whose centers lie in the requested frequency interval.
    fun static int[] frequencyBins(AudioBuffer source, int fftSize, float low, float high) {
        int selected[0];
        if(source==null || !source.loaded() || fftSize<2 || fftSize>32768 ||
           (fftSize & (fftSize-1)) || !(low>=0.0 && high>=low &&
           high<=source.sampleRate()*0.5)) return selected;
        Math.ceil(low*fftSize/source.sampleRate()) $ int => int first;
        Math.floor(high*fftSize/source.sampleRate()) $ int => int last;
        for(first => int bin; bin<=last; bin++) selected << bin;
        return selected;
    }

    // Fractional zero-based frame position. Mode 0 is linear and 1 is cubic.
    fun static float interpolate(AudioBuffer source, float frame, int channel, int mode) {
        if(source==null || channel<0 || channel>=source.channels() ||
           !(frame>=0.0 && frame<=source.frames()-1) || (mode!=0 && mode!=1))
            return Math.sqrt(-1.0);
        Math.floor(frame) $ int => int left;
        if(left==source.frames()-1) return source.sampleAt(left,channel);
        frame-left => float fraction;
        source.sampleAt(left,channel) => float a;
        source.sampleAt(left+1,channel) => float b;
        if(mode==0) return a+(b-a)*fraction;
        source.sampleAt(Math.max(0,left-1) $ int,channel) => float before;
        source.sampleAt(Math.min(source.frames()-1,left+2) $ int,channel) => float after;
        0.5*(fraction*(b-before+
            fraction*(2.0*before-5.0*a+4.0*b-after+
            fraction*(3.0*(a-b)+after-before))))+a => float sample;
        return Math.max(-1.0,Math.min(1.0,sample));
    }
}

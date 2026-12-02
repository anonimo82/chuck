@import "./AudioWaveChannels.ck";

public class AudioWaveSpatial {
    // Apply a channel map, allowing the same input channel more than once.
    fun static int route(AudioBuffer source, int map[], AudioBuffer result) {
        if(source==null || !source.loaded() || result==null || map==null ||
           map.size()<1 || map.size()>8 || source.frames()>33554432/map.size()) return 0;
        for(auto channel : map)
            if(channel<0 || channel>=source.channels()) return 0;
        float samples[source.frames()*map.size()];
        for(0=>int frame;frame<source.frames();frame++)
            for(0=>int channel;channel<map.size();channel++)
                source.sampleAt(frame,map[channel])=>samples[frame*map.size()+channel];
        return result.importSamples(source.sampleRate(),map.size(),samples);
    }

    // Constant-power mono pan and mid/side width for stereo input.
    fun static int stereo(AudioBuffer source, float pan, float width, AudioBuffer result) {
        if(source==null || !source.loaded() || result==null || source.channels()>2 ||
           source.frames()>16777216 || !(pan>=-1 && pan<=1 && width>=0 && width<=2)) return 0;
        (pan+1)*pi/4=>float angle;
        Math.cos(angle)=>float left;
        Math.sin(angle)=>float right;
        float samples[source.frames()*2];
        for(0=>int frame;frame<source.frames();frame++) {
            source.sampleAt(frame,0)=>float a;
            if(source.channels()==1) {
                a*left=>samples[frame*2];
                a*right=>samples[frame*2+1];
            } else {
                source.sampleAt(frame,1)=>float b;
                (a+b)*0.5=>float mid;
                (a-b)*0.5*width=>float side;
                Math.max(-1,Math.min(1,(mid+side)*Math.min(1,left*Math.sqrt(2))))=>samples[frame*2];
                Math.max(-1,Math.min(1,(mid-side)*Math.min(1,right*Math.sqrt(2))))=>samples[frame*2+1];
            }
        }
        return result.importSamples(source.sampleRate(),2,samples);
    }

    // Convolve mono with caller-provided left and right impulse responses.
    fun static int binaural(AudioBuffer source, float left[], float right[], AudioBuffer result) {
        if(source==null || !source.loaded() || source.channels()!=1 || result==null ||
           left==null || right==null || left.size()<1 || left.size()!=right.size() ||
           left.size()>512 || source.frames()>8000000/left.size()) return 0;
        for(0=>int i;i<left.size();i++)
            if(!(left[i]>=-16 && left[i]<=16 && right[i]>=-16 && right[i]<=16)) return 0;
        int frames;
        source.frames()+left.size()-1=>frames;
        float samples[frames*2];
        for(0=>int i;i<source.frames();i++) {
            source.sampleAt(i,0)=>float sample;
            for(0=>int tap;tap<left.size();tap++) {
                sample*left[tap]+=>samples[(i+tap)*2];
                sample*right[tap]+=>samples[(i+tap)*2+1];
            }
        }
        for(0=>int i;i<samples.size();i++) Math.max(-1,Math.min(1,samples[i]))=>samples[i];
        return result.importSamples(source.sampleRate(),2,samples);
    }
}

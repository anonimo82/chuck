@import "AudioIO";

public class AudioWaveSpectral {
    fun static int valid(AudioBuffer audio, int size, int window) {
        return audio!=null && audio.loaded() && size>=32 && size<=16384 &&
               !(size & (size-1)) && window>=0 && window<=2;
    }

    // Columns are time frames and rows in each column are frequency samples.
    fun static float[] map(AudioBuffer audio, int channel, int size, int window,
                           int columns, int rows, float floorHz) {
        float none[0];
        if(!valid(audio,size,window) || channel<0 || channel>=audio.channels() ||
           columns<1 || columns>1024 || rows<2 || rows>4096 ||
           !(floorHz>=0.0 && floorHz<audio.sampleRate()*0.5)) return none;
        float output[columns*rows], bins[size/2+1];
        for(0 => int column; column<columns; column++) {
            ((column+0.5)*audio.frames()/columns) $ int => int center;
            if(!audio.exportSpectralFrame(channel,center,size,window,bins)) return none;
            for(0 => int row; row<rows; row++) {
                row $ float/(rows-1) => float t;
                t*size*0.5 => float index;
                if(floorHz>0.0)
                    floorHz*Math.pow(audio.sampleRate()*0.5/floorHz,t)*size/audio.sampleRate() => index;
                Math.min(size/2,index) => index;
                Math.floor(index) $ int => int low;
                Math.min(size/2,low+1) $ int => int high;
                bins[low]+(bins[high]-bins[low])*(index-low) => output[column*rows+row];
            }
        }
        return output;
    }

    // Region records contain first/exclusive-end frame, low/high Hz, and a linear gain.
    fun static int edit(AudioBuffer audio, int size, int window, int overlap, float regions[]) {
        if(!valid(audio,size,window) || regions==null || regions.size()<5 || regions.size()>320 ||
           regions.size()%5 || (overlap!=2 && overlap!=4)) return 0;
        size/overlap => int hop;
        (audio.frames()+hop-1)/hop+overlap-1 => int blocks;
        size/2+1 => int bins;
        if(blocks*bins>8388608) return 0;
        float mask[blocks*bins];
        for(0 => int i; i<mask.size(); i++) 1.0 => mask[i];
        for(0 => int i; i<regions.size(); 5 +=> i) {
            if(!(regions[i]>=0.0 && regions[i+1]>regions[i] && regions[i+1]<=audio.frames() &&
                 regions[i+2]>=0.0 && regions[i+3]>=regions[i+2] &&
                 regions[i+3]<=audio.sampleRate()*0.5 && regions[i+4]>=0.0 && regions[i+4]<=16.0))
                return 0;
            Math.ceil(regions[i+2]*size/audio.sampleRate()) $ int => int low;
            Math.floor(regions[i+3]*size/audio.sampleRate()) $ int => int high;
            for(0 => int block; block<blocks; block++) {
                Math.max(0,Math.min(audio.frames()-1,block*hop+hop-size/2)) => float center;
                if(center<regions[i] || center>=regions[i+1]) continue;
                for(low => int bin; bin<=high; bin++) regions[i+4] *=> mask[block*bins+bin];
            }
        }
        return audio.applySpectralMask(size,overlap,window,mask);
    }
}

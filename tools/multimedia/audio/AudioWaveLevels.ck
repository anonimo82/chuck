@import "./AudioWaveEdit.ck";

public class AudioWaveLevels {
    fun static int gain(AudioBuffer audio, float coefficient) {
        if(audio==null || !audio.loaded() || !(Math.fabs(coefficient)<=16.0)) return 0;
        AudioWaveClip.rawRange(audio,0,audio.frames()) @=> float samples[];
        for(0 => int i; i<samples.size(); i++)
            Math.max(-1.0,Math.min(1.0,samples[i]*coefficient)) => samples[i];
        return AudioWaveEdit.replace(audio,samples);
    }

    fun static int decibels(AudioBuffer audio, float db) {
        if(!(db>= -300.0 && db<=20.0*Math.log10(16.0))) return 0;
        return gain(audio,Math.pow(10.0,db/20.0));
    }

    fun static int normalize(AudioBuffer audio, float target, int removeDC, int independent) {
        if(audio==null || !audio.loaded() || !(target>=0.0 && target<=1.0) ||
           (removeDC!=0 && removeDC!=1) || (independent!=0 && independent!=1)) return 0;
        audio.channels() => int channels;
        AudioWaveClip.rawRange(audio,0,audio.frames()) @=> float samples[];
        float centers[channels], peaks[channels];
        if(removeDC) {
            for(0 => int i; i<samples.size(); i++) samples[i] +=> centers[i%channels];
            for(0 => int channel; channel<channels; channel++) audio.frames() /=> centers[channel];
        }
        for(0 => int i; i<samples.size(); i++) {
            centers[i%channels] -=> samples[i];
            (i%channels)*independent => int channel;
            Math.max(peaks[channel],Math.fabs(samples[i])) => peaks[channel];
        }
        for(0 => int i; i<samples.size(); i++) {
            peaks[(i%channels)*independent] => float peak;
            if(peak>0.0) target/peak *=> samples[i];
        }
        return AudioWaveEdit.replace(audio,samples);
    }

    fun static float rms(AudioBuffer audio) {
        if(audio==null || !audio.loaded()) return Math.sqrt(-1.0);
        0.0 => float squares;
        for(0 => int frame; frame<audio.frames(); frame++)
            for(0 => int channel; channel<audio.channels(); channel++) {
                audio.valueAt(frame,channel) => float sample;
                sample*sample +=> squares;
            }
        return Math.sqrt(squares/(audio.frames()*audio.channels()));
    }

    // K weighting at the reference rate, accumulated in 100 ms hops.
    fun static float[] weightedBlocks(AudioBuffer audio, int pad) {
        if(audio==null || !audio.loaded() || audio.sampleRate()!=48000 ||
           audio.channels()>2 || pad<0 || pad>15) return null;
        float blocks[(audio.frames()+pad*4800)/4800];
        for(0 => int channel; channel<audio.channels(); channel++) {
            float previousIn, olderIn, previousShelf, olderShelf, previousOut, olderOut;
            for(0 => int frame; frame<blocks.size()*4800; frame++) {
                0.0 => float input;
                if(frame<audio.frames()) audio.valueAt(frame,channel) => input;
                1.53512485958697*input-2.69169618940638*previousIn+
                1.19839281085285*olderIn+1.69065929318241*previousShelf-
                0.73248077421585*olderShelf => float shelf;
                shelf-2.0*previousShelf+olderShelf+1.99004745483398*previousOut-
                0.99007225036621*olderOut => float filtered;
                filtered*filtered +=> blocks[frame/4800];
                previousIn => olderIn;
                input => previousIn;
                previousShelf => olderShelf;
                shelf => previousShelf;
                previousOut => olderOut;
                filtered => previousOut;
            }
        }
        return blocks;
    }

    // ITU-R BS.1770 integrated gating.
    fun static float lufs(AudioBuffer audio) {
        weightedBlocks(audio,0) @=> float blocks[];
        if(blocks==null || blocks.size()<4) return Math.sqrt(-1.0);
        float windows[blocks.size()-3];
        Math.pow(10.0,(-70.0+0.691)/10.0) => float absolute;
        0.0 => float power;
        0 => int count;
        for(0 => int i; i<windows.size(); i++) {
            (blocks[i]+blocks[i+1]+blocks[i+2]+blocks[i+3])/19200.0 => windows[i];
            if(windows[i]>absolute) { windows[i] +=> power; count++; }
        }
        if(count==0) return Math.log(0.0);
        Math.max(absolute,0.1*power/count) => float gate;
        0.0 => power;
        0 => count;
        for(auto window : windows)
            if(window>gate) { window +=> power; count++; }
        return -0.691+10.0*Math.log10(power/count);
    }

    // Ungated momentary (4 hops) or short-term (30 hops) measurements.
    fun static float[] loudnessWindows(AudioBuffer audio, int hops) {
        if(hops!=4 && hops!=30) return null;
        return windows(weightedBlocks(audio,0),hops);
    }

    fun static float[] windows(float blocks[], int hops) {
        if(blocks==null || hops<1 || hops>blocks.size()) return null;
        float powers[blocks.size()-hops+1];
        0.0=>float sum;
        for(0=>int i; i<blocks.size(); i++) {
            blocks[i] +=> sum;
            if(i>=hops) blocks[i-hops] -=> sum;
            if(i>=hops-1) Math.max(0.0,sum)/(4800*hops)=>powers[i-hops+1];
        }
        for(0=>int i; i<powers.size(); i++) -0.691+10*Math.log10(powers[i])=>powers[i];
        return powers;
    }

    // EBU Tech 3342, including post-roll for file-based measurements.
    fun static float loudnessRange(AudioBuffer audio) {
        windows(weightedBlocks(audio,15),30) @=> float levels[];
        if(levels==null) return Math.sqrt(-1.0);
        float admitted[0];
        0.0=>float power;
        for(auto level : levels) {
            if(level < -70.0) continue;
            admitted << level;
            Math.pow(10.0,level/10.0) +=> power;
        }
        if(!admitted.size()) return 0.0;
        10.0*Math.log10(power/admitted.size())-20.0=>float gate;
        admitted.sort();
        0=>int first;
        while(admitted[first]<gate) first++;
        admitted.size()-1-first=>int count;
        return admitted[first+(Math.round(count*0.95) $ int)]-
               admitted[first+(Math.round(count*0.10) $ int)];
    }

    fun static int normalizeLoudness(AudioBuffer audio, float target) {
        if(!(target>= -70.0 && target<=0.0)) return 0;
        lufs(audio) => float measured;
        if(!(Math.fabs(measured)<1000.0)) return 0;
        Math.pow(10.0,(target-measured)/20.0) => float factor;
        if(audio.peak()*factor>1.0) return 0;
        for(0 => int frame; frame<audio.frames(); frame++)
            for(0 => int channel; channel<audio.channels(); channel++)
                if(Math.fabs(audio.valueAt(frame,channel))*factor>1.0) return 0;
        return gain(audio,factor);
    }
}

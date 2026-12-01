@import "MidiFileIO";

public class MediaMidiScale {
    0xfff=>int mask;
    int root;

    // Bit n enables the pitch class n semitones above the root.
    fun int configure(int tonic, int pitchClasses) {
        if(tonic<0 || tonic>11 || pitchClasses<1 || pitchClasses>0xfff) return 0;
        tonic=>root;
        pitchClasses=>mask;
        return 1;
    }

    fun int includes(int pitch) {
        if(pitch<0 || pitch>127) return 0;
        return (mask>>((pitch+12-root)%12))&1;
    }

    fun int nearest(int pitch) {
        if(pitch<0 || pitch>127) return -1;
        for(0=>int delta; delta<12; delta++) {
            if(includes(pitch-delta)) return pitch-delta;
            if(includes(pitch+delta)) return pitch+delta;
        }
        return -1;
    }

    // Build a chord by stepping through enabled scale degrees.
    fun int addChord(MidiSequence sequence, int track, int tick, int length,
                     int channel, int pitch, int velocity, int degrees[]) {
        if(sequence==null || !includes(pitch) || degrees==null ||
           degrees.size()<1 || degrees.size()>128) return 0;
        int pitches[0];
        for(auto degree : degrees) {
            if(degree<0 || degree>127) return 0;
            pitch=>int key;
            for(0=>int step; step<degree; step++) {
                key++;
                while(key<=127 && !includes(key)) key++;
                if(key>127) return 0;
            }
            pitches << key;
        }
        return sequence.addChord(track,tick,length,channel,pitches,velocity);
    }

    // cents is an equal-tempered note coordinate in hundredths of a semitone.
    // Custom tuning offsets can be added before conversion to synth frequency.
    fun static float frequency(float cents, float a4) {
        if(!(cents>= -24000 && cents<=24000 && a4>=1 && a4<=20000)) return -1.0;
        return a4*Math.pow(2.0,(cents-6900.0)/1200.0);
    }

    fun static float centsAt(float frequency, float a4) {
        if(!(frequency>0 && frequency<=1000000 && a4>=1 && a4<=20000)) return -1.0;
        return 6900.0+1200.0*Math.log2(frequency/a4);
    }
}

@import "MidiFileIO";

public class MediaMusicalTime {
    int ppq;
    // Tempo entries are (tick, seconds at entry, seconds per tick).
    vec3 tempos[0];
    // Meter entries are (tick, zero-based bar, numerator, denominator).
    vec4 meters[0];

    // Build an independent snapshot of the conductor track.
    fun int load(MidiSequence sequence) {
        if(sequence==null || sequence.ticksPerQuarter()<1 || sequence.ticksPerQuarter()>32767 ||
           sequence.tracks()<1) return 0;
        sequence.ticksPerQuarter()=>int division;
        vec3 tempoMap[0];
        vec4 meterMap[0];
        tempoMap << @(0,0,0.5/division);
        meterMap << @(0,0,4,4);
        for(0=>int i; i<sequence.events(0); i++) {
            if(sequence.byteAt(0,i,0)!=0xff) continue;
            sequence.tickAt(0,i)=>int tick;
            sequence.byteAt(0,i,1)=>int kind;
            sequence.sizeAt(0,i)=>int size;
            if(kind==0x51) {
                if(size!=6 || sequence.byteAt(0,i,2)!=3) return 0;
                (sequence.byteAt(0,i,3)<<16)|(sequence.byteAt(0,i,4)<<8)|sequence.byteAt(0,i,5)=>int micros;
                if(micros<1) return 0;
                tempoMap[tempoMap.size()-1]=>vec3 prev;
                @(tick,prev.y+(tick-prev.x)*prev.z,micros/1000000.0/division)=>vec3 entry;
                if(tick==prev.x) entry=>tempoMap[tempoMap.size()-1];
                else tempoMap << entry;
            } else if(kind==0x58) {
                if(size!=7 || sequence.byteAt(0,i,2)!=4) return 0;
                sequence.byteAt(0,i,3)=>int beats;
                sequence.byteAt(0,i,4)=>int power;
                if(beats<1 || power<0 || power>7) return 0;
                meterMap[meterMap.size()-1]=>vec4 prev;
                Math.ceil((tick-prev.x)/(4.0*division*prev.z/prev.w))=>float offset;
                @(tick,prev.y+offset,beats,1<<power)=>vec4 entry;
                if(tick==prev.x) entry=>meterMap[meterMap.size()-1];
                else meterMap << entry;
            }
        }
        division=>ppq;
        tempoMap @=> tempos;
        meterMap @=> meters;
        return 1;
    }

    fun float secondsAt(float tick) {
        if(!ppq || !(tick>=0 && tick<=268435455)) return -1.0;
        for(tempos.size()-1=>int i; i>=0; i--)
            if(tick>=tempos[i].x) return tempos[i].y+(tick-tempos[i].x)*tempos[i].z;
        return -1.0;
    }

    fun float tickAtSeconds(float elapsed) {
        if(!ppq || !(elapsed>=0 && elapsed<=secondsAt(268435455))) return -1.0;
        for(tempos.size()-1=>int i; i>=0; i--)
            if(elapsed>=tempos[i].y)
                return Math.min(268435455.0,tempos[i].x+(elapsed-tempos[i].y)/tempos[i].z);
        return -1.0;
    }

    fun float beatAt(float tick) {
        if(!ppq || !(tick>=0 && tick<=268435455)) return -1.0;
        return tick/ppq;
    }

    fun float tickAtBeat(float beat) {
        if(!ppq || !(beat>=0 && beat<=268435455.0/ppq)) return -1.0;
        return beat*ppq;
    }

    fun int indexAtTick(float tick) {
        if(!ppq || !(tick>=0 && tick<=268435455)) return -1;
        for(meters.size()-1=>int i; i>=0; i--)
            if(tick>=meters[i].x) return i;
        return -1;
    }

    // Zero-based (bar, beat in bar), with fractional beats for subdivisions.
    fun vec2 barAt(float tick) {
        indexAtTick(tick)=>int i;
        if(i<0) return @(-1,-1);
        meters[i]=>vec4 meter;
        (tick-meter.x)/(4.0*ppq/meter.w)=>float beat;
        Math.floor(beat/meter.z)=>float bars;
        return @(meter.y+bars,beat-bars*meter.z);
    }

    fun float tickAtBar(int bar, float beat) {
        if(!ppq || bar<0 || bar>268435455 || !(beat>=0)) return -1.0;
        for(meters.size()-1=>int i; i>=0; i--) {
            meters[i]=>vec4 meter;
            if(bar<meter.y) continue;
            if(beat>=meter.z) return -1.0;
            meter.x+((bar-meter.y)*meter.z+beat)*(4.0*ppq/meter.w)=>float tick;
            if(tick>268435455 || (i+1<meters.size() && tick>=meters[i+1].x)) return -1.0;
            return tick;
        }
        return -1.0;
    }

    // Rate is samples per second or video frames per second.
    fun float unitsAt(float tick, float unitsPerSecond) {
        if(!(unitsPerSecond>0 && unitsPerSecond<=1000000)) return -1.0;
        secondsAt(tick)=>float elapsed;
        if(elapsed<0) return -1.0;
        return elapsed*unitsPerSecond;
    }

    fun float tickAtUnits(float units, float unitsPerSecond) {
        if(!(unitsPerSecond>0 && unitsPerSecond<=1000000)) return -1.0;
        return tickAtSeconds(units/unitsPerSecond);
    }
}

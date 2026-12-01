@import "AudioIO";
@import "KeyframeIO";

public class AudioWaveEqualizer {
    fun static int valid(AudioBuffer audio, int size) {
        return audio!=null && audio.loaded() && size>=32 && size<=16384 && !(size & (size-1));
    }

    fun static float chebyshev(int order, float x) {
        if(x<=1.0) return Math.cos(order*Math.acos(x));
        return Math.cosh(Math.min(200.0,order*Math.log(x+Math.sqrt(x*x-1.0))));
    }

    // Shape 0/1/2/3 is low/high/band pass/band stop. Family 0/1/2 is Butterworth/I/II.
    fun static int filter(AudioBuffer audio, int size, int shape, int family, int order,
                          float low, float high, float decibels) {
        if(!valid(audio,size) || shape<0 || shape>3 || family<0 || family>2 ||
           order<1 || order>16 || !(low>0.0 && low<audio.sampleRate()*0.5) ||
           (shape>=2 && !(high>low && high<audio.sampleRate()*0.5)) ||
           (family!=0 && !(decibels>=0.1 && decibels<=96.0))) return 0;
        float gains[size/2+1];
        Math.tan(pi*low/audio.sampleRate()) => float first;
        first => float last;
        if(shape>=2) Math.tan(pi*high/audio.sampleRate()) => last;
        Math.sqrt(Math.pow(10.0,decibels/10.0)-1.0) => float ripple;
        for(0 => int bin; bin<gains.size(); bin++) {
            Math.tan(pi*Math.min(bin $ float/size,0.499999999)) => float w;
            w/first => float x;
            if(shape==1) first/Math.max(1e-30,w) => x;
            if(shape>=2) {
                Math.fabs(w*w-first*last)/Math.max(1e-30,w*(last-first)) => x;
                if(shape==3) 1.0/Math.max(1e-30,x) => x;
            }
            if(family==0) 1.0/Math.sqrt(1.0+Math.pow(x,2*order)) => gains[bin];
            else if(family==1) {
                ripple*chebyshev(order,x) => float term;
                1.0/Math.sqrt(1.0+term*term) => gains[bin];
            } else {
                chebyshev(order,1.0/Math.max(1e-30,x)) => float term;
                Math.fabs(term)/Math.sqrt(term*term+ripple*ripple) => gains[bin];
            }
        }
        return audio.applyFrequencyResponse(gains);
    }

    fun static int graphic(AudioBuffer audio, int size, float frequencies[], float gainsDb[]) {
        if(!valid(audio,size) || frequencies==null || gainsDb==null || frequencies.size()<1 ||
           frequencies.size()>4096 || frequencies.size()!=gainsDb.size()) return 0;
        KeyframeCurve curve;
        for(0 => int i; i<frequencies.size(); i++) {
            if(!(frequencies[i]>=1.0 && frequencies[i]<=audio.sampleRate()*0.5 &&
                 gainsDb[i]>= -96.0 && gainsDb[i]<=24.0) ||
               !curve.add(Math.log(frequencies[i]),gainsDb[i],"linear")) return 0;
        }
        return curveResponse(audio,size,curve,1);
    }

    // The curve domain is Hz, or natural-log Hz for graphic EQ.
    fun static int curveResponse(AudioBuffer audio, int size, KeyframeCurve curve, int logarithmic) {
        if(!valid(audio,size) || curve==null || curve.count()<1 ||
           (logarithmic!=0 && logarithmic!=1)) return 0;
        float gains[size/2+1];
        for(0 => int bin; bin<gains.size(); bin++) {
            bin $ float*audio.sampleRate()/size => float frequency;
            if(logarithmic) Math.log(Math.max(1.0,frequency)) => frequency;
            curve.valueAt(frequency) => float gain;
            if(!(gain>= -96.0 && gain<=24.0)) return 0;
            Math.pow(10.0,gain/20.0) => gains[bin];
        }
        return audio.applyFrequencyResponse(gains);
    }

    fun static int importResponse(AudioBuffer audio, int size, string path) {
        if(path==null) return 0;
        KeyframeCurve curve;
        if(!curve.load(path)) return 0;
        return curveResponse(audio,size,curve,0);
    }

    // RBJ biquad magnitude. Mode 0 is peaking, 1 low shelf, 2 high shelf.
    fun static int parametric(AudioBuffer audio, int size, int mode, float hz, float gain, float q) {
        if(!valid(audio,size) || mode<0 || mode>2 ||
           !(hz>0.0 && hz<audio.sampleRate()*0.5 && gain>= -24.0 && gain<=24.0 &&
             q>=0.1 && q<=32.0)) return 0;
        2.0*pi*hz/audio.sampleRate() => float angle;
        Math.cos(angle) => float cosine;
        Math.sin(angle)/(2.0*q) => float alpha;
        Math.pow(10.0,gain/40.0) => float a;
        [1.0+alpha*a,-2.0*cosine,1.0-alpha*a] @=> float numerator[];
        [1.0+alpha/a,-2.0*cosine,1.0-alpha/a] @=> float denominator[];
        if(mode!=0) {
            Math.sqrt(2.0*a)*Math.sin(angle) => float slope;
            (mode==1 ? cosine : -cosine) => float c;
            a*((a+1.0)-(a-1.0)*c+slope) => numerator[0];
            2.0*a*((a-1.0)-(a+1.0)*c) => numerator[1];
            a*((a+1.0)-(a-1.0)*c-slope) => numerator[2];
            (a+1.0)+(a-1.0)*c+slope => denominator[0];
            -2.0*((a-1.0)+(a+1.0)*c) => denominator[1];
            (a+1.0)+(a-1.0)*c-slope => denominator[2];
            if(mode==2) {
                -1.0 *=> numerator[1];
                -1.0 *=> denominator[1];
            }
        }
        float gains[size/2+1];
        for(0 => int bin; bin<gains.size(); bin++) {
            2.0*pi*bin/size => float w;
            Math.cos(w) => float c1;
            Math.cos(2.0*w) => float c2;
            Math.sin(w) => float s1;
            Math.sin(2.0*w) => float s2;
            @(numerator[0]+numerator[1]*c1+numerator[2]*c2,numerator[1]*s1+numerator[2]*s2)
                .magnitude() => float top;
            @(denominator[0]+denominator[1]*c1+denominator[2]*c2,denominator[1]*s1+denominator[2]*s2)
                .magnitude() => float bottom;
            top/bottom => gains[bin];
        }
        return audio.applyFrequencyResponse(gains);
    }
}

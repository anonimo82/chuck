@import "../audio/AudioWaveClip.ck";
@import "./MediaMidiClock.ck";

public class MediaTimecode {
    int nibbles[8];
    int expected;
    int direction;
    vec4 label;
    int rate;

    // Rate codes: 24, 25, 29.97 drop-frame, 30.
    fun static int valid(vec4 stamp, int code) {
        if(code<0 || code>3) return 0;
        (code==0 ? 24 : (code==1 ? 25 : 30))=>int nominal;
        return stamp.x>=0 && stamp.x<24 && stamp.x==Math.floor(stamp.x) &&
            stamp.y>=0 && stamp.y<60 && stamp.y==Math.floor(stamp.y) &&
            stamp.z>=0 && stamp.z<60 && stamp.z==Math.floor(stamp.z) &&
            stamp.w>=0 && stamp.w<nominal && stamp.w==Math.floor(stamp.w) &&
            (code!=2 || (stamp.y $ int)%10==0 || stamp.z!=0 || stamp.w>=2);
    }

    fun static int[] quarterFrames(vec4 stamp, int code) {
        int result[0];
        if(!valid(stamp,code)) return result;
        return [stamp.w $ int & 15,0x10|(stamp.w $ int >> 4),
            0x20|(stamp.z $ int & 15),0x30|(stamp.z $ int >> 4),
            0x40|(stamp.y $ int & 15),0x50|(stamp.y $ int >> 4),
            0x60|(stamp.x $ int & 15),0x70|(code<<1)|(stamp.x $ int >> 4)];
    }

    // One forward group spans two frames. The label is the transmitted position.
    fun static int sendQuarterFrames(vec4 stamp, int code, MediaMidiEndpoint sink) {
        quarterFrames(stamp,code) @=> int words[];
        if(!words.size() || sink==null) return 0;
        (code==0 ? 24.0 : (code==1 ? 25.0 : (code==2 ? 30000.0/1001.0 : 30.0)))=>float fps;
        now=>time start;
        for(0=>int i; i<words.size(); i++) {
            start+(i/(4*fps))::second=>now;
            if(!MediaMidiClock.sendStatus(sink,0xf1,words[i],0)) return 0;
        }
        start+(2.0/fps)::second=>now;
        return 1;
    }

    fun int quarterFrame(int data) {
        if(data<0 || data>127) return -1;
        data>>4=>int part;
        if(expected==0) {
            if(part!=0 && part!=7) return -1;
            (part==0 ? 1 : -1)=>direction;
        } else if(part!=(direction>0 ? expected : 7-expected)) {
            0=>expected;
            return -1;
        }
        data&15=>nibbles[part];
        expected++;
        if(expected<8) return 0;
        0=>expected;
        if(nibbles[7]>7) return -1;
        nibbles[7]>>1=>int code;
        @(((nibbles[7]&1)<<4)|nibbles[6],(nibbles[5]<<4)|nibbles[4],
          (nibbles[3]<<4)|nibbles[2],(nibbles[1]<<4)|nibbles[0])=>vec4 stamp;
        if(!valid(stamp,code)) return -1;
        stamp=>label;
        code=>rate;
        return 1;
    }

    fun static int[] fullFrame(int device, vec4 stamp, int code) {
        int empty[0];
        if(device<0 || device>127 || !valid(stamp,code)) return empty;
        return [0xf0,0x7f,device,1,1,(code<<5)|(stamp.x $ int),
                stamp.y $ int,stamp.z $ int,stamp.w $ int,0xf7];
    }

    fun int readFullFrame(int bytes[], int device) {
        if(bytes==null || bytes.size()!=10 || device<0 || device>127 ||
           bytes[0]!=0xf0 || bytes[1]!=0x7f || (bytes[2]!=device && bytes[2]!=0x7f) ||
           bytes[3]!=1 || bytes[4]!=1 || bytes[5]<0 || bytes[5]>127 || bytes[9]!=0xf7) return 0;
        bytes[5]>>5=>int code;
        @(bytes[5]&31,bytes[6],bytes[7],bytes[8])=>vec4 stamp;
        if(!valid(stamp,code)) return 0;
        stamp=>label;
        code=>rate;
        0=>expected=>direction;
        return 1;
    }

    fun static int[] machineCommand(int device, int command) {
        int empty[0];
        if(device<0 || device>127 || command<1 || command>13) return empty;
        return [0xf0,0x7f,device,6,command,0xf7];
    }

    fun static int readMachineCommand(int bytes[], int device) {
        if(bytes==null || bytes.size()!=6 || device<0 || device>127 ||
           bytes[0]!=0xf0 || bytes[1]!=0x7f || (bytes[2]!=device && bytes[2]!=0x7f) ||
           bytes[3]!=6 || bytes[4]<1 || bytes[4]>13 || bytes[5]!=0xf7) return -1;
        return bytes[4];
    }

    fun static int put(int bits[], int start, int count, int value) {
        for(0=>int i; i<count; i++) (value>>i)&1=>bits[start+i];
        return count;
    }

    fun static int get(int bits[], int start, int count) {
        0=>int value;
        for(0=>int i; i<count; i++) bits[start+i]<<i |=> value;
        return value;
    }

    // One forward LTC frame. Use a frame-aligned buffer and integer sample rate.
    fun static int encodeLtc(vec4 stamp, int code, int sampleRate, AudioBuffer result) {
        if(!valid(stamp,code) || result==null || sampleRate<16000 || sampleRate>192000) return 0;
        int bits[80];
        put(bits,0,4,(stamp.w $ int)%10);
        put(bits,8,2,(stamp.w $ int)/10);
        (code==2)=>bits[10];
        put(bits,16,4,(stamp.z $ int)%10);
        put(bits,24,3,(stamp.z $ int)/10);
        put(bits,32,4,(stamp.y $ int)%10);
        put(bits,40,3,(stamp.y $ int)/10);
        put(bits,48,4,(stamp.x $ int)%10);
        put(bits,56,2,(stamp.x $ int)/10);
        put(bits,64,16,0xbffc);
        0=>int parity;
        for(auto bit : bits) parity^bit=>parity;
        parity=>bits[code==1 ? 59 : 27];
        (code==0 ? 24.0 : (code==1 ? 25.0 : (code==2 ? 30000.0/1001.0 : 30.0)))=>float fps;
        Math.round(sampleRate/fps) $ int=>int samples;
        float pcm[samples];
        -0.75=>float level;
        for(0=>int bit; bit<80; bit++) {
            -level=>level;
            for(0=>int half; half<2; half++) {
                if(half && bits[bit]) -level=>level;
                for(samples*(2*bit+half)/160=>int i; i<samples*(2*bit+half+1)/160; i++) level=>pcm[i];
            }
        }
        return result.importSamples(sampleRate,1,pcm);
    }

    fun int decodeLtc(AudioBuffer input, int code) {
        if(input==null || !input.loaded() || input.channels()!=1 || code<0 || code>3) return 0;
        (code==0 ? 24.0 : (code==1 ? 25.0 : (code==2 ? 30000.0/1001.0 : 30.0)))=>float fps;
        input.frames()=>int samples;
        if(samples<320 || Math.fabs(samples-Math.round(input.sampleRate()/fps))>1) return 0;
        return decodeAt(input,code,0,samples);
    }

    // Search a bounded range for the next forward LTC frame.
    fun int scanLtc(AudioBuffer input, int code, int first, int last) {
        if(input==null || !input.loaded() || input.channels()!=1 || code<0 || code>3 ||
           first<0 || last<first || last>input.frames() || last-first>16000) return -1;
        (code==0 ? 24.0 : (code==1 ? 25.0 : (code==2 ? 30000.0/1001.0 : 30.0)))=>float fps;
        Math.round(input.sampleRate()/fps) $ int=>int samples;
        if(samples<320) return -1;
        for(first=>int at; at<last && at<=input.frames()-samples; at++) {
            if(at>0 && (input.sampleAt(at,0)>0)==(input.sampleAt(at-1,0)>0)) continue;
            if(decodeAt(input,code,at,samples)) return at;
        }
        return -1;
    }

    fun int decodeAt(AudioBuffer input, int code, int offset, int samples) {
        if(input==null || code<0 || code>3 || samples<320 || offset<0 ||
           offset>input.frames()-samples) return 0;
        int bits[80];
        int previous;
        for(0=>int bit; bit<80; bit++) {
            input.sampleAt(offset+samples*(4*bit+1)/320,0)=>float firstHalf;
            input.sampleAt(offset+samples*(4*bit+3)/320,0)=>float lastHalf;
            if(Math.fabs(firstHalf)<0.02 || Math.fabs(lastHalf)<0.02 ||
               (bit>0 && (firstHalf>0)==previous)) return 0;
            (firstHalf>0)!=(lastHalf>0)=>bits[bit];
            (lastHalf>0)=>previous;
        }
        0=>int parity;
        for(auto bit : bits) parity^bit=>parity;
        if(parity || get(bits,64,16)!=0xbffc || bits[10]!=(code==2) ||
           get(bits,0,4)>9 || get(bits,16,4)>9 || get(bits,32,4)>9 || get(bits,48,4)>9) return 0;
        @(get(bits,48,4)+10*get(bits,56,2),get(bits,32,4)+10*get(bits,40,3),
          get(bits,16,4)+10*get(bits,24,3),get(bits,0,4)+10*get(bits,8,2))=>vec4 stamp;
        if(!valid(stamp,code)) return 0;
        stamp=>label;
        code=>rate;
        return 1;
    }
}

// Draw a visual explanation from an executed example's measured result.
@import "RasterIO";
@import "VectorIO";
@import "VideoIO";

320=>int W;
180=>int H;
string family;
string summary;
float values[0];
string numbers[0];

fun void ensure(int ok,string task) {
    if (!ok) {
        <<< "ERROR",task >>>;
        me.exit();
    }
}

fun void caption(VectorImage textLayer,string text,int x,int y,int size,int color) {
    textLayer.addText(text,"Segoe UI",size,650,0,x,y,color,1);
}

fun void badge(RasterImage frame,VectorImage textLayer,string text,int x,int y,int width,int color) {
    frame.fillRect(x,y,width,35,32,55,78,255);
    caption(textLayer,text,x+8,y+8,12,color);
}

fun void session(RasterImage frame,VectorImage textLayer,float t) {
    frame.fillRect(22,28,276,127,25,48,70,255);
    frame.fillRect(22,28,276,32,42,70,94,255);
    caption(textLayer,family=="ARD-06" ? "Session Title" : "Timeline session",34,35,15,0xd4e7fd);
    for (0=>int i;i<4;i++) frame.line(22,69+i*18,297,69+i*18,56,85,110,255);
    if (family=="ARD-08" && t>0.38) {
        frame.fillRect(25,75,270,24,46,99,102,255);
        caption(textLayer,"MIDI track",34,77,13,0xa7f4ce);
    } else if (family=="ARD-02" && t>0.38 && numbers.size()) {
        badge(frame,textLayer,numbers[0]+" samples/s",139,96,145,0xa7f4ce);
    } else if (family=="ARD-01" && t>0.38) {
        badge(frame,textLayer,"0 audio sources",35,102,119,0xd4e7fd);
        badge(frame,textLayer,"0 MIDI sources",161,102,122,0xa7f4ce);
    }
}

fun void midiEvent(RasterImage frame,VectorImage textLayer,float t) {
    for (0=>int x;x<8;x++) frame.line(21+39*x,39,21+39*x,151,46,70,94,255);
    for (0=>int y;y<6;y++) frame.line(21,46+y*19,294,46+y*19,46,70,94,255);
    if (family=="ARD-23") {
        (32+201*t)$int=>int x;
        frame.fillRect(x,88,49,10,140,237,182,255);
        caption(textLayer,"Source port",21,15,13,0xc0d5f3);
        caption(textLayer,"Destination",213,15,13,0xc0d5f3);
        if (numbers.size()) caption(textLayer,"Routed note  "+numbers[0],185,154,13,0x8beabd);
    } else if (family=="ARD-38") {
        frame.fillRect(48,105,4,36,140,237,182,255);
        caption(textLayer,"Tempo",24,145,12,0xa7f4ce);
        if (t<0.44) {
            frame.fillRect(174,65,5,74,241,163,111,255);
            caption(textLayer,"CC 7 / 64",153,47,13,0xf1a36f);
        }
        caption(textLayer,t<0.44 ? "Volume event at tick 50" : "Volume event removed",21,15,14,0xc0d5f3);
    } else {
        caption(textLayer,"Program change",21,15,14,0xc0d5f3);
        if (t>0.38 && numbers.size()>1) {
            frame.fillRect(58,43,3,111,243,185,110,255);
            badge(frame,textLayer,"Program  "+numbers[1],64,72,140,0xa7f4ce);
        }
    }
}

fun void transport(RasterImage frame,VectorImage textLayer,float t) {
    frame.line(20,88,301,88,91,127,153,255);
    int play;
    if (family=="ARD-57") (Math.min(1,2.0*t)*130)$int=>play;
    else (280*t)$int=>play;
    for (0=>int beat;beat<5;beat++) {
        20+70*beat=>int x;
        frame.line(x,74,x,101,103,145,168,255);
        if (family=="ARD-48" || family=="ARD-51") {
            (beat==0 || beat==4 ? 29 : 14)=>int height;
            if (family=="ARD-51" && values.size()>=2)
                (32*values[beat==0 || beat==4 ? 0 : 1])$int=>height;
            frame.fillRect(x-2,73-height,6,height,133,232,171,255);
        }
    }
    frame.fillCircle(20+play,88,6,247,193,111,255);
    if (family=="ARD-47" && numbers.size()) {
        caption(textLayer,"120 BPM",22,27,15,0xc0d5f3);
        caption(textLayer,numbers[numbers.size()-1]+" seconds per beat",22,121,15,0xa7f4ce);
    }
    if (family=="ARD-48" && numbers.size()>1) {
        caption(textLayer,"Tick "+numbers[0],21,121,12,0xc0d5f3);
        caption(textLayer,"Tick "+numbers[1],208,121,12,0xc0d5f3);
    }
    if (family=="ARD-49" && numbers.size()>1) {
        caption(textLayer,"Tick "+numbers[0],20,27,14,0xc0d5f3);
        caption(textLayer,"Sample "+numbers[1],149,123,14,0xa7f4ce);
    }
    if (family=="ARD-50" && numbers.size()>=2) {
        frame.line(160,63,160,119,247,193,111,255);
        caption(textLayer,numbers[numbers.size()-1]+" s anchor",170,108,13,0xa7f4ce);
    }
    if (family=="ARD-51") caption(textLayer,"Downbeat accent",20,121,15,0xa7f4ce);
    if (family=="ARD-52") badge(frame,textLayer,"MMC Play",20,115,98,0xa7f4ce);
    if (family=="ARD-57") badge(frame,textLayer,t<0.5 ? "Playing" : "Stopped",20,115,98,0xa7f4ce);
    if (family=="ARD-65" && numbers.size())
        caption(textLayer,"Video mark maps to sample "+numbers[numbers.size()-1],20,121,13,0xa7f4ce);
}

fun void signal(RasterImage frame,VectorImage textLayer,float t) {
    if (family=="ARD-44" && values.size()>=2) {
        values[values.size()-2]=>float low;
        values[values.size()-1]=>float high;
        frame.line(22,105,299,105,91,127,153,255);
        for (0=>int i;i<=5;i++) frame.line(23+54*i,99,23+54*i,111,91,127,153,255);
        frame.fillCircle(23+((low-420)*7)$int,105,6,137,182,235,255);
        if(t>0.38) frame.fillCircle(23+((high-420)*7)$int,105,6,139,234,184,255);
        caption(textLayer,"A4  "+numbers[values.size()-2]+" Hz",25,46,15,0xc0d5f3);
        if (t>0.38) caption(textLayer,"Quarter-tone  "+numbers[values.size()-1]+" Hz",83,122,13,0xa7f4ce);
        return;
    }
    if (family=="ARD-21") {
        badge(frame,textLayer,"Dry input",23,37,96,0xa7f4ce);
        badge(frame,textLayer,"Processed",23,101,96,0xc0d5f3);
        badge(frame,textLayer,"Monitor",205,48,90,0xa7f4ce);
        frame.line(119,54,204,64,139,234,184,255);
        if(values.size()) {
            frame.fillCircle(119+(85*t)$int,55+(9*t)$int,5,247,193,111,255);
            caption(textLayer,"Output sample  "+numbers[0],176,102,12,0xd4e7fd);
        }
        return;
    }
    if (family=="ARD-53") {
        (t<0.4 ? 0 : 1)=>int aligned;
        frame.line(25,60,294,60,91,127,153,255);
        frame.line(25,108,294,108,91,127,153,255);
        frame.line(25,148,294,148,91,127,153,255);
        (aligned ? 182 : 92)=>int directX;
        frame.line(directX,60,directX,40,128,180,236,255);
        frame.line(182,108,182,88,247,193,111,255);
        if(aligned) frame.line(182,148,182,123,139,234,184,255);
        caption(textLayer,"Direct",24,28,12,0xc0d5f3);
        caption(textLayer,"Hardware +3 samples",24,76,12,0xc0d5f3);
        if (aligned && numbers.size()) caption(textLayer,"Aligned sum  "+numbers[0],189,127,12,0xa7f4ce);
    }
}

fun void spectrum(RasterImage frame,VectorImage textLayer,float t) {
    SinOsc oscillator=>FFT fft=>blackhole;
    440=>oscillator.freq;
    256=>fft.size;
    256::samp=>now;
    fft.upchuck().cvals() @=> complex bins[];
    0.0001=>float peak;
    for (0=>int i;i<bins.size();i++) Math.max(peak,(bins[i]$polar).mag)=>peak;
    caption(textLayer,"440 Hz oscillator → FFT",25,18,15,0xe2edff);
    frame.line(24,142,296,142,91,127,153,255);
    for (0=>int i;i<bins.size();i++) {
        (Math.min(1,2.4*t)*86*Math.sqrt((bins[i]$polar).mag/peak))$int=>int height;
        if (height>0) frame.fillRect(25+268*i/bins.size(),142-height,2,height,120,225,172,255);
    }
    caption(textLayer,bins.size()+" complex bins",25,151,12,0xc0d5f3);
    oscillator =< fft;
    fft =< blackhole;
}

fun void valuePlot(RasterImage frame,VectorImage textLayer,float t) {
    Math.min(5,values.size())$int=>int count;
    0.000001=>float peak;
    for (0=>int i;i<count;i++) Math.max(peak,Math.fabs(values[i]))=>peak;
    if (!count) {
        frame.fillRect(40,54,94,69,34,64,91,255);
        frame.fillRect(184,54,94,69,t>0.45 ? 49 : 34,t>0.45 ? 102 : 64,91,255);
        frame.line(134,88,184,88,247,193,111,255);
        caption(textLayer,"Input",64,79,13,0xc0d5f3);
        caption(textLayer,"Output",201,79,13,0xa7f4ce);
        if(t>0.45) {
            (summary.length()>43 ? summary.substring(0,40)+"..." : summary)=>string line;
            caption(textLayer,line,24,134,11,0xd4e7fd);
        }
        return;
    }
    272/count=>int cell;
    frame.line(24,93,296,93,91,127,153,255);
    for (0=>int i;i<count;i++) {
        (Math.min(1,Math.max(0,2.2*t-0.18*i))*59*Math.fabs(values[i])/peak)$int=>int height;
        24+i*cell=>int x;
        if (height>0) frame.fillRect(x+8,values[i]<0 ? 93 : 93-height,cell-16,height,120,225,172,255);
        frame.line(x,94,x,100,91,127,153,255);
        if (t>0.40) caption(textLayer,numbers[i],x+8,158,12,0xd4e7fd);
    }
}

ensure(me.args()==3,"provide the family, measured result file and output prefix");
me.arg(0)=>family;
FileIO input;
ensure(input.open(me.arg(1),FileIO.READ),"read the measured result");
input.readLine().trim()=>summary;
input.close();
for (0=>int i;i<summary.length();) {
    summary.charAt(i)=>int c;
    if ((c>=48 && c<=57) || c==45) {
        i=>int first;
        i++;
        while (i<summary.length()) {
            summary.charAt(i)=>c;
            if ((c<48 || c>57) && c!=46) break;
            i++;
        }
        summary.substring(first,i-first)=>string token;
        if (token!="-") {
            Std.atof(token)=>float value;
            values << value;
            if (value==Math.round(value) && Math.fabs(value)<1000000000) Std.itoa(value$int)=>token;
            numbers << token;
        }
    } else i++;
}
VideoWriter writer;
ensure(writer.open(me.arg(2)+"result.mkv",W,H,12),"open the measured-result animation");
int output[W*H*4];
int textPixels[W*H*4];
for (0=>int i;i<30;i++) {
    i/29.0=>float t;
    RasterImage frame;
    VectorImage textLayer;
    ensure(frame.create(W,H) && frame.fill(11,21,40,255) && textLayer.create(W,H),"create the results canvas");
    if (" ARD-01 ARD-02 ARD-06 ARD-08 ".find(" "+family+" ")>=0) session(frame,textLayer,t);
    else if (" ARD-23 ARD-38 ARD-45 ".find(" "+family+" ")>=0) midiEvent(frame,textLayer,t);
    else if (" ARD-47 ARD-48 ARD-49 ARD-50 ARD-51 ARD-52 ARD-57 ARD-65 ".find(" "+family+" ")>=0)
        transport(frame,textLayer,t);
    else if (" ARD-21 ARD-44 ARD-53 ".find(" "+family+" ")>=0) signal(frame,textLayer,t);
    else if (family=="ARD-61") spectrum(frame,textLayer,t);
    else valuePlot(frame,textLayer,t);
    ensure(textLayer.exportPixels(W,H,textPixels) && frame.composite(0,0,W,H,textPixels,1) &&
        frame.exportPixels(output) && writer.appendFrame(output),"record the measured result");
}
ensure(writer.finish(),"finish the measured result visualization");

// Visualize the notes and PCM samples returned by the editing APIs.
@import "RasterIO";
@import "VectorIO";
@import "VideoIO";
@import "MidiFileIO";
@import "../../tools/multimedia/audio/AudioWaveGenerator.ck";
@import "../../tools/multimedia/audio/AudioWaveDynamics.ck";
@import "../../tools/multimedia/audio/AudioWaveLevels.ck";
@import "../../tools/multimedia/audio/AudioWaveEffects.ck";
@import "../../tools/multimedia/audio/AudioWaveTime.ck";
@import "../../tools/multimedia/audio/AudioWaveRecording.ck";
@import "../../tools/multimedia/audio/AudioWaveSpectral.ck";
@import "../../tools/multimedia/audio/AudioWavePlayback.ck";
@import "../../tools/multimedia/audio/AudioWaveChain.ck";
@import "../../tools/multimedia/midi/MediaTimelineRender.ck";
@import "../../tools/multimedia/midi/MediaTimelineTakes.ck";

320=>int W;
180=>int H;

fun void ensure(int ok,string task) {
    if (!ok) {
        <<< "ERROR",task >>>;
        me.exit();
    }
}

fun void samples(RasterImage frame,AudioBuffer buffer,int top,int span,int r,int g,int b) {
    21+top=>int center;
    frame.line(15,center,305,center,65,84,108,255);
    for (0=>int x;x<288;x++) {
        x*span/288=>int first;
        if (first>=buffer.frames()) break;
        Math.min(buffer.frames(),Math.max(first+1,(x+1)*span/288))$int=>int last;
        0.0=>float peak=>float valley;
        for (first=>int i;i<last;i++) {
            buffer.sampleAt(i,0)=>float value;
            Math.max(peak,value)=>peak;
            Math.min(valley,value)=>valley;
        }
        frame.line(16+x,center-(28*peak)$int,16+x,center-(28*valley)$int,r,g,b,255);
    }
}

fun void wave(RasterImage frame,VectorImage label,int id,float t) {
    AudioBuffer source, result;
    float data[800];
    for (0=>int i;i<data.size();i++) {
        (0.12+0.78*Math.pow(Math.sin(pi*i/800),2))*Math.sin(0.23*i)=>data[i];
    }
    if (id==42 || id==43) {
        for (0=>int i;i<data.size();i++) 0.0=>data[i];
        for (0=>int i;i<40;i++) 0.86*Math.cos(i*0.41)*Math.pow(0.9,i)=>data[93+i];
    }
    ensure(source.importSamples(8000,1,data) && result.copyFrom(source),"prepare input and working PCM buffers");
    string change;
    if (id==13) {
        ensure(AudioWaveGenerator.tone(result,800,8000,0,85+210*t,0.65),"render the oscillator");
        "Sine  "+(85+210*t)$int+" Hz"=>change;
    } else if (id==15) {
        ensure(AudioWaveGenerator.sweep(result,800,8000,0,90,90+500*t,0.65,0.65,0),"render the increasing frequency sweep");
        "Sweep  90 to "+(90+500*t)$int+" Hz"=>change;
    } else if (id==18) {
        if (t>0.42) ensure(AudioWaveLevels.gain(result,-1.0),"invert the sample polarity");
        (t>0.42 ? "Polarity  inverted" : "Polarity  original")=>change;
    } else if (id==19) {
        ensure(AudioWaveLevels.normalize(result,0.9-0.42*t,0,0),"normalize to the specified target peak");
        "Target peak  "+((90-42*t)$int)+"%"=>change;
    } else if (id==21) {
        ensure(AudioWaveDynamics.compress(result,-12.0,1.0+5*t,0.0,0.0,0.0,0.0),
            "compress the input using the selected ratio");
        "Ratio  "+(1+5*t)$int+":1"=>change;
    } else if (id==22) {
        ensure(AudioWaveDynamics.limit(result,-3.0-9*t,0.02),"limit the highest sample peaks");
        "Ceiling  "+(-3-9*t)$int+" dB"=>change;
    } else if (id==23) {
        ensure(AudioWaveDynamics.gate(result,-23+16*t,30,0,0),"gate the quieter input");
        "Gate  "+(-23+16*t)$int+" dB"=>change;
    } else if (id==40) {
        if (t>0.3) ensure(AudioWaveTime.fade(result,0,800,0,2),"apply the fade curve to the PCM");
        "Fade in"=>change;
    } else if (id==42) {
        ensure(AudioWaveEffects.delay(result,[180,360],[0.65*t,0.36*t],0.0,1.0,800),"add two delayed replicas");
        "Echo taps  180 / 360 samples"=>change;
    } else if (id==43) {
        ensure(AudioWaveEffects.reverb(result,0,0.7,0.25,0.6*t,800),"render the decay tail");
        "Room reflections"=>change;
    } else if (id==44) {
        ensure(AudioWaveEffects.shape(result,0,1+3*t),"clip the peaks with increasing gain");
        "Drive  "+(1+3*t)$int+"x"=>change;
    }
    Math.max(source.frames(),result.frames())$int=>int span;
    label.addText(change,"Segoe UI",15,650,0,16,6,0xe2edff,1);
    if (id==13 || id==15) {
        samples(frame,result,66,span,253,186,116);
        label.addText(result.frames()+" PCM samples","Segoe UI",12,650,0,16,143,0xc0d5f3,1);
    } else {
        label.addText("BEFORE","Segoe UI",10,650,0,16,28,0xc0d5f3,1);
        label.addText("AFTER","Segoe UI",10,650,0,16,103,0xfdbb74,1);
        samples(frame,source,51,span,142,182,229);
        samples(frame,result,125,span,253,186,116);
    }
}

class ShowreelClipSignal extends AudioWaveEffect {
    fun int process(AudioBuffer audio) { return AudioWaveEffects.shape(audio,0,4.0); }
}

class ShowreelAttenuate extends AudioWaveEffect {
    fun int process(AudioBuffer audio) { return AudioWaveLevels.gain(audio,0.5); }
}

fun void captureSamples(RasterImage frame,VectorImage label,int id,float t) {
    AudioBuffer buffer;
    if (id==64) {
        AudioBuffer clipped, result;
        AudioWaveChain chain;
        ShowreelClipSignal clip;
        ShowreelAttenuate attenuate;
        ensure(buffer.importSamples(8000,1,[0.3,0.41,0.75]) && clipped.copyFrom(buffer) &&
            clip.process(clipped) && chain.add(clip)>=0 && chain.add(attenuate)>=0 && chain.render(buffer,result),
            "apply clipping followed by attenuation");
        samples(frame,buffer,27,3,142,182,229);
        if (t>0.28) samples(frame,clipped,77,3,243,156,111);
        if (t>0.58) samples(frame,result,127,3,139,234,184);
        label.addText("Source","Segoe UI",12,650,0,18,8,0xc0d5f3,1);
        if(t>0.28) label.addText("1   Clip","Segoe UI",12,650,0,18,59,0xf1a36f,1);
        if(t>0.58) label.addText("2   Attenuate","Segoe UI",12,650,0,18,109,0xa7f4ce,1);
        return;
    }
    if (id==55) {
        ensure(AudioWaveGenerator.tone(buffer,2048,8192,0,512,0.5) &&
            AudioWaveSpectral.edit(buffer,256,2,4,[0.0,2048.0,0.0,4096.0,1.0]),
            "perform the spectral reconstruction");
        label.addText("Spectrum → reconstructed PCM","Segoe UI",15,650,0,18,14,0xc0d5f3,1);
        samples(frame,buffer,67,Math.min(96,8+(88*t)$int)$int,253,186,116);
        label.addText(buffer.frames()+" reconstructed samples","Segoe UI",12,650,0,18,140,0xa7f4ce,1);
        return;
    }
    if (id==58) {
        Gain sink=>blackhole;
        ensure(buffer.importSamples((second/samp)$int,1,[0.2,0.4,0.6,0.8]) &&
            AudioWavePlayback.play(buffer,1,2,1.0,1,-1,[sink $ UGen]),"play only the selected interval");
        sink =< blackhole;
        frame.fillRect(92,43,134,79,33,78,97,255);
        label.addText("Play selected samples 1–2","Segoe UI",15,650,0,18,14,0xc0d5f3,1);
        frame.line(92+(133*t)$int,43,92+(133*t)$int,121,139,234,184,255);
    } else if (id==59) {
        ensure(buffer.importSamples(8000,1,[0.0,0.0,0.75,0.0]),"prepare the recorded impulse");
        AudioWaveRecording.latency(buffer,0,0,0.5)=>int measured;
        label.addText("Detected delay  "+measured+" samples","Segoe UI",15,650,0,18,14,0xc0d5f3,1);
    } else {
        Step input;
        0.25=>input.next;
        ensure(AudioWaveRecording.capture([input $ UGen],now,id==56 ? 8 : 12,0.0,0,buffer),
            "capture the actual mono input samples");
        label.addText(id==56 ? buffer.channels()+" mono channel" : "Capture length  "+buffer.frames()+" samples",
            "Segoe UI",15,650,0,18,14,0xc0d5f3,1);
    }
    268/buffer.frames()=>int width;
    frame.line(25,107,294,107,91,127,153,255);
    for (0=>int i;i<buffer.frames();i++) {
        if (t*1.35*buffer.frames()<i) break;
        (60*buffer.sampleAt(i,0))$int=>int height;
        frame.fillRect(25+i*width,107-Math.max(2,height)$int,width-4,Math.max(2,height)$int,247,193,111,255);
        label.addText(""+i,"Segoe UI",10,650,0,25+i*width,118,0xc0d5f3,1);
    }
    label.addText("Sample index","Segoe UI",12,650,0,25,142,0xc0d5f3,1);
}

fun void piano(RasterImage frame,VectorImage label,int id,float t) {
    MidiSequence seq;
    ensure(seq.create(480,120.0) && seq.addNote(0,43,122,0,60,93) &&
        seq.addNote(0,249,150,0,64,100) && seq.addNote(0,513,128,0,67,86),"build the MIDI phrase");
    int data[5];
    int before[15];
    for (0=>int i;i<3;i++) {
        ensure(seq.noteData(0,i,data),"read the input note");
        for (0=>int j;j<5;j++) data[j]=>before[5*i+j];
    }
    if (id==37) ensure(seq.setNote(0,0,43+(210*t)$int,122,60,93,0),"move the MIDI onset");
    else if (id==39) ensure(seq.quantize(0,120,t),"quantize the MIDI notes toward the grid");
    else if (id==40 && t>0.37) {
        for (0=>int i;i<3;i++)
            ensure(seq.setNote(0,i,before[5*i],before[5*i+1],before[5*i+3]+12,before[5*i+4],0),
                "transpose the notes one octave");
    } else if (id==42 && t>0.35) {
        ensure(seq.addChord(0,675,130,0,[60,64,67],94),"insert a three-note chord");
    } else if (id==43) ensure(seq.scaleLengths(0,1.0+t),"resize all notes together");
    for (0=>int i;i<=8;i++) frame.line(16+i*36,33,16+i*36,165,48,71,96,255);
    for (0=>int i;i<8;i++) frame.line(16,38+i*17,304,38+i*17,48,71,96,255);
    for (0=>int i;i<3;i++) frame.fillRect(16+before[5*i]*288/960,153-(before[5*i+3]-58)*5,
        before[5*i+1]*288/960,8,66,97,135,255);
    for (0=>int i;i<seq.notes(0);i++) {
        ensure(seq.noteData(0,i,data),"read the edited note");
        frame.fillRect(16+data[0]*288/960,153-(data[3]-58)*5,data[1]*288/960,6,132,238,172,255);
    }
    label.addText("Original","Segoe UI",13,650,0,18,10,0x88aed9,1);
    label.addText("Edited","Segoe UI",13,650,0,116,10,0x84eeac,1);
}

fun void drawRegions(RasterImage frame,MediaTimelinePlaylist playlist,AudioBuffer audio,int y) {
    frame.fillRect(22,y,276,43,34,60,82,255);
    for (0=>int i;i<playlist.regions.size();i++) {
        playlist.regions[i] @=> MediaTimelineRegion region;
        22+region.start*20=>int x;
        20*region.length-2=>int width;
        4+9*(i%2)=>int row;
        frame.fillRect(x,y+row,width,26,i==0 ? 56 : 78,i==0 ? 125 : 153,155,255);
        for (0=>int j;j<width;j++) {
            audio.sampleAt(region.offset+j*region.length/width,0)=>float sample;
            frame.line(x+j,y+row+17,x+j,y+row+17-(13*sample)$int,247,193,111,255);
        }
    }
}

fun void editTimeline(RasterImage frame,VectorImage label,int id,float t) {
    MediaTimelineSession session;
    ensure(session.create(8000,2,480,120.0),"create the editable session");
    if (id==16) {
        ensure(session.addTrack(0,1)==0,"add the target MIDI track");
        MidiCapture take;
        ensure(take.create(480,120.0) && take.append(0.0,0x90,60,90) && take.append(0.25,0x80,60,0),
            "capture a note-on and note-off");
        frame.fillRect(22,76,276,61,34,60,82,255);
        label.addText("Captured note events","Segoe UI",13,650,0,22,18,0xc0d5f3,1);
        frame.fillCircle(71,53,5,131,232,174,255);
        frame.fillCircle(148,53,5,241,185,115,255);
        if (t>0.38) {
            ensure(MediaTimelineTakes.placeMidi(session,0,take,120,480,0)>=0,"place the captured MIDI take");
            session.tracks[0].selected().at(0) @=> MediaTimelineRegion region;
            int data[5];
            ensure(session.sequences[region.source].noteData(0,0,data),"read the placed note");
            frame.fillRect(22+(region.start+data[0])*276/600,103,data[1]*276/600,9,131,232,174,255);
            label.addText("MIDI track | tick "+region.start,"Segoe UI",13,650,0,22,143,0xa7f4ce,1);
        }
        return;
    }
    AudioBuffer audio;
    ensure(audio.importSamples(8000,1,[0.25,0.5,0.75,1.0,0.25,0.5,0.75,1.0]) &&
        session.addAudio(audio)==0 && session.addTrack(1,0)==0 && session.addRegion(0,0,0,0,8)==0,
        "create the eight-sample source clip");
    session.tracks[0].selected() @=> MediaTimelinePlaylist playlist;
    if (id==15) ensure(playlist.split(0,4),"split the clip into adjacent regions");
    drawRegions(frame,playlist,audio,37);
    string outcome;
    if (t>0.38) {
        if (id==9) {
            ensure(playlist.trim(0,2,3),"set the duration to three samples");
            "Length  "+playlist.at(0).length+" samples"=>outcome;
        } else if (id==10) {
            ensure(session.tracks[0].clonePlaylist()==1 && session.tracks[0].select(1),"copy the playlist");
            session.tracks[0].selected() @=> playlist;
            if (t>0.69) ensure(playlist.remove(0),"edit the copy independently");
            "Copy  "+playlist.regions.size()+" regions"=>outcome;
        } else if (id==11) {
            ensure(playlist.remove(0),"remove the selected region");
            "Regions  "+playlist.regions.size()=>outcome;
        } else if (id==12) {
            ensure(playlist.rippleDelete(2,3),"delete three samples and close the gap");
            "Removed 3 samples | gap closed"=>outcome;
        } else if (id==13) {
            ensure(session.addRegion(0,0,0,2,4)==1,"overlap the second region with the first");
            "Two clips overlap on this track"=>outcome;
        } else if (id==14) {
            4=>playlist.at(0).fadeIn;
            AudioBuffer result;
            ensure(MediaTimelineRender.audioTrack(session,0,result),"render the audible samples after the fade");
            samples(frame,result,108,8,253,186,116);
            "Fade in | first 4 samples"=>outcome;
        } else if (id==15) {
            ensure(playlist.groupRegions([0,1],7) && playlist.moveGroup(7,3),"move both grouped regions together");
            "Group 7 | both regions moved +3"=>outcome;
        }
    }
    if (id!=14 || t<=0.38) drawRegions(frame,playlist,audio,105);
    label.addText("Original track","Segoe UI",13,650,0,22,13,0xc0d5f3,1);
    if (outcome.length()) label.addText(outcome,"Segoe UI",13,650,0,22,151,0xa7f4ce,1);
}

fun void openCaptureGate(Step left) {
    2::samp=>now;
    0.8=>left.next;
}

fun void takes(RasterImage frame,VectorImage label,int id,float t) {
    MediaTimelineSession session;
    ensure(session.create((second/samp)$int,2,480,120.0) &&
        session.addTrack(1,0)==0 && session.addTrack(1,0)==1,"prepare two input tracks");
    Step left,right;
    0.25=>left.next;
    0.5=>right.next;
    now=>time origin;
    if (id==17)
        MediaTimelineTakes.punch(session,[0,1],[left $ UGen,right $ UGen],origin+2::samp,origin+10::samp,5,0.0,0,null,0);
    else if (id==20) {
        spork ~ openCaptureGate(left);
        MediaTimelineTakes.punch(session,[0,1],[left $ UGen,right $ UGen],now,now+10::samp,0,0.7,3,null,0);
    } else {
        MediaTimelineTakes.cycle(session,[0,1],[left $ UGen,right $ UGen],now,4,2,10);
        if (id==19 && t>0.45) {
            MediaTimelineTakes.comp(session.tracks[0],[1,0,0,2,0,2,0,2,2,2])=>int composite;
            ensure(composite>=0 && session.tracks[0].select(composite),"assemble the selected takes");
        }
    }
    ensure(session.audio.size()>0,"read the captured source samples");
    string title;
    if (id==17) "Punch-out at input sample 10"=>title;
    if (id==18) "Loop takes  "+session.audio.size()/2=>title;
    if (id==19) (t>0.45 ? "Comp | two selected segments" : "Recorded takes")=>title;
    if (id==20) "Gate opens at level 0.7"=>title;
    label.addText(title,"Segoe UI",15,650,0,21,9,0xc0d5f3,1);
    for (0=>int track;track<2;track++) {
        44+56*track=>int y;
        frame.fillRect(22,y,276,43,34,60,82,255);
        session.tracks[track].selected() @=> MediaTimelinePlaylist playlist;
        for (0=>int i;i<playlist.regions.size();i++) {
            playlist.at(i) @=> MediaTimelineRegion region;
            session.audio[region.source] @=> AudioBuffer input;
            22+region.start*20=>int x;
            20*region.length-2=>int width;
            if (t>=0.25) {
                frame.fillRect(x,y+5,width,31,i%2 ? 78 : 56,i%2 ? 153 : 125,155,255);
                for (0=>int j;j<width;j++) {
                    input.sampleAt(region.offset+j*region.length/width,0)=>float sample;
                    frame.line(x+j,y+24,x+j,y+24-(19*sample)$int,247,193,111,255);
                }
            }
        }
    }
    if (id==17) {
        22+(Math.min(260,300*t))$int=>int x;
        frame.line(x,38,x,147,231,247,215,255);
    }
    if (id==20 && t>0.25) label.addText("First recorded sample  "+session.audio[0].sampleAt(0,0),
        "Segoe UI",12,650,0,22,153,0xa7f4ce,1);
}

ensure(me.args()==3,"provide domain, family number and output prefix");
Std.atoi(me.arg(1))=>int id;
VideoWriter writer;
ensure(writer.open(me.arg(2)+"result.mkv",W,H,12),"open the animation recorder");
int output[W*H*4];
int textPixels[W*H*4];
for (0=>int i;i<30;i++) {
    RasterImage frame;
    VectorImage label;
    ensure(frame.create(W,H) && frame.fill(11,21,40,255) && label.create(W,H),"create the audio editor view");
    if (me.arg(0)=="AUD" && id>=55) captureSamples(frame,label,id,i/29.0);
    else if (me.arg(0)=="AUD") wave(frame,label,id,i/29.0);
    else if (id>=9 && id<=16) editTimeline(frame,label,id,i/29.0);
    else if (id>=17 && id<=20) takes(frame,label,id,i/29.0);
    else piano(frame,label,id,i/29.0);
    ensure(label.exportPixels(W,H,textPixels) && frame.composite(0,0,W,H,textPixels,1) &&
        frame.exportPixels(output) && writer.appendFrame(output),"record the visible editing result");
}
ensure(writer.finish(),"finish the audio proof");
<<< "production canvas",W,H,"frames",30 >>>;

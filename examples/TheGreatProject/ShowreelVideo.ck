// Working views of video playback, edits, frame effects and export.
@import "RasterIO";
@import "VideoIO";
@import "AudioIO";
@import "VectorIO";
@import "SubtitleIO";
@import "../../tools/multimedia/video/VideoFrameMatte.ck";
@import "../../tools/multimedia/video/VideoFrameGraphics.ck";
@import "../../tools/multimedia/video/VideoTimeline.ck";
@import "../../tools/multimedia/video/VideoTimelineEdit.ck";
@import "../../tools/multimedia/video/VideoTimelineRetime.ck";
@import "../../tools/multimedia/video/VideoTimelineBatch.ck";
@import "../../tools/multimedia/video/VideoTimelineSync.ck";
@import "../../tools/multimedia/video/VideoTimelineComposite.ck";
@import "../../tools/multimedia/video/VideoFrameHistory.ck";
@import "../../tools/multimedia/video/VideoCaptionCue.ck";
@import "../../tools/multimedia/video/VideoFrameChain.ck";
@import "../../tools/multimedia/audio/AudioWaveDynamics.ck";
@import "../../tools/multimedia/audio/AudioWaveEqualizer.ck";
@import "../../tools/multimedia/audio/AudioWaveEffects.ck";
@import "../../tools/multimedia/audio/AudioWaveSpatial.ck";
@import "../../tools/multimedia/video/VideoFrameComposite.ck";
@import "../../tools/multimedia/video/VideoFrameEffects.ck";
@import "../../tools/multimedia/video/VideoFrameMotion.ck";

320=>int W;
180=>int H;
float coverage[W*H];
int rgba[W*H*4];
VideoFrameHistory history;

fun void ensure(int ok,string task) {
    if (!ok) {
        <<< "ERROR",task >>>;
        me.exit();
    }
}

fun int byte(float v) { return Math.min(255,Math.max(0, v))$int; }

fun void blank(RasterImage frame) {
    ensure(frame.create(W,H) && frame.fill(11,21,40,255),"clear the video workspace");
}

fun void copy(RasterImage dest,RasterImage source) {
    ensure(dest.copyFrom(source,1),"carry the frame into the next processing step");
}

fun void makeShot(RasterImage frame,float t,int alternative) {
    ensure(frame.create(W,H),"create the procedural source frame");
    for (0=>int y;y<H;y++) {
        if (alternative) frame.fillRect(0,y,W,1,byte(19+56*y/180.0),byte(79+70*y/180.0),162,255);
        else frame.fillRect(0,y,W,1,byte(88+104*y/180.0),byte(49+52*y/180.0),109,255);
    }
    for (0=>int x;x<W;x++) {
        1+(103+12*Math.sin(0.034*x+3*t)+6*Math.cos(0.06*x))$int=>int hill;
        1+(132+8*Math.sin(0.073*x+4*t))$int=>int bank;
        if (alternative) {
            frame.fillRect(x,hill,1,H-hill,37,122,105,255);
            frame.fillRect(x,bank,1,H-bank,12,68,90,255);
        } else {
            frame.fillRect(x,hill,1,H-hill,114,56,105,255);
            frame.fillRect(x,bank,1,H-bank,42,36,77,255);
        }
    }
    (32+256*t)$int=>int x;
    (60+15*Math.cos(t*2*pi))$int=>int y;
    frame.fillCircle(x,y,23,alternative ? 151 : 250,alternative ? 222 : 174,185,255);
    frame.fillCircle(x-5,y-6,9,252,239,205,255);
    frame.fillRect(21,116,15,37,44,124,151,255);
    frame.fillRect(41,104,20,47,63,146,173,255);
    for (0=>int j;j<14;j++) frame.fillCircle(15+(j*41)%287,13+(j*29)%65,1,206,206,230,255);
}

fun void present(RasterImage canvas,RasterImage frame,int x,int y,int width,int height) {
    RasterImage preview;
    copy(preview,frame);
    ensure(preview.resize(width,height),"scale the preview");
    int data[width*height*4];
    ensure(preview.exportPixels(data) && canvas.composite(x,y,width,height,data,1.0),"show a live editing preview");
}

fun void waveform(RasterImage canvas,AudioBuffer buffer,int top,int height,int channel,int r,int g,int b) {
    buffer.frames()=>int size;
    for (0=>int x;x<288;x++) {
        buffer.valueAt(x*size/288,channel)=>float sample;
        canvas.line(16+x,top+height/2,16+x,top+height/2-(height*sample/2)$int,r,g,b,255);
    }
}

fun void soundTrack(RasterImage canvas,float t,int id) {
    AudioBuffer dry,wet;
    float samples[640*2];
    for (0=>int i;i<640;i++) {
        (0.25+0.58*Math.fabs(Math.sin(i*0.019)))=>float envelope;
        (envelope*(0.6*Math.sin(i*0.11)+0.4*Math.sin(i*0.77)))=>samples[2*i];
        (envelope*Math.sin(i*0.18))=>samples[2*i+1];
    }
    ensure(dry.importSamples(8000,2,samples) && wet.copyFrom(dry),"prepare two silent PCM channels for visualization");
    if (id==77) ensure(wet.fade(0,640,0.0,1.0),"apply the fade to the soundtrack");
    else if (id==78) ensure(AudioWaveDynamics.gate(wet,-14.0,20.0,0.0,0.0),"gate the quieter input");
    else if (id==79) ensure(AudioWaveEqualizer.filter(wet,32,0,0,2,330.0,1000.0,0.0),"filter the source samples");
    else if (id==80) ensure(AudioWaveEffects.delay(wet,[120],[0.68],0.5,1.0,640),"add a delayed copy of the signal");
    else if (id==81) wet.balance(0.7);
    else if (id==82) ensure(AudioWaveSpatial.route(dry,[1,0],wet),"swap the stereo channels");
    else if (id==30) {
        float tone[4800];
        for (0=>int i;i<tone.size();i++) 0.6*Math.sin(i*2*pi*440/48000)=>tone[i];
        ensure(dry.importSamples(48000,1,tone) && VideoTimelineRetime.stretchAudio(dry,0.75,wet),
            "stretch the soundtrack without resampling pitch");
    }
    canvas.fillRect(12,101,296,69,11,21,40,255);
    waveform(canvas,dry,102,25,0,158,181,231);
    waveform(canvas,wet,139,25,0,242,160,197);
    (16+287*t)$int=>int x;
    canvas.line(x,106,x,163,242,223,171,255);
    VectorImage labels;
    labels.create(W,H);
    labels.addText("IN  "+dry.frames()+" samples","Segoe UI",10,650,0,20,104,0xd3e0f8,1);
    labels.addText("OUT  "+wet.frames()+" samples","Segoe UI",10,650,0,20,142,0xf2a0c5,1);
    ensure(labels.exportPixels(W,H,rgba) && canvas.composite(0,0,W,H,rgba,1.0),"label the measured input and output");
}

fun void drawEditTrack(RasterImage output,VideoTimeline editor,int top) {
    output.fillRect(59,top,244,26,32,49,72,255);
    for (auto region : editor.tracks[0].regions) {
        for (0=>int i;i<region.length;i++) {
            region.offset+i=>int sourceFrame;
            59+(region.start+i)*12=>int x;
            output.fillRect(x,top+2,11,22,region.source ? 57 : 82+8*sourceFrame,
                region.source ? 156+4*sourceFrame : 110,220-5*sourceFrame,255);
            output.fillRect(x+2,top+19-sourceFrame%9,7,3,242,224,175,255);
        }
    }
}

fun void editExample(RasterImage output,float t,int id) {
    blank(output);
    RasterImage clip, preview;
    makeShot(clip,0.25,0);
    VideoTimeline editor;
    ensure(editor.create(W,H,24,1,1,1,0) && editor.addTrack()==0 &&
        editor.still(clip,40)==0 && editor.place(0,0,3,0,10)==0,"prepare ten source frames");
    if (id==18) {
        RasterImage nextClip;
        makeShot(nextClip,0.65,1);
        ensure(VideoTimelineEdit.setInOut(editor,0,0,3,7) && editor.still(nextClip,40)==1 &&
            editor.place(0,1,7,4,6)==1,"prepare two clips with handles at their shared edit");
    }
    if (id==20)
        ensure(VideoTimelineEdit.split(editor,0,0,4),"prepare the shared edit at frame four");
    drawEditTrack(output,editor,104);
    if (t>=0.28) {
        if (id==15) ensure(VideoTimelineEdit.duplicate(editor,0,0,10),"duplicate the selected region");
        if (id==16) ensure(VideoTimelineEdit.setInOut(editor,0,0,5,13),"trim the source in point");
        if (id==17) ensure(VideoTimelineEdit.rippleDelete(editor,0,3,4),"delete four frames and close the gap");
        if (id==18) ensure(VideoTimelineEdit.roll(editor,0,0,1,2),"move the shared edit while retaining the end frame");
        if (id==19) ensure(VideoTimelineEdit.slip(editor,0,0,2),"shift the source without moving its placement");
        if (id==20) {
            VideoTimelineEdit.copy(editor,0,0) @=> MediaTimelineRegion copied;
            ensure(copied!=null && VideoTimelineEdit.paste(editor,0,copied,2,0),"insert a copy and move the tail");
        }
    }
    drawEditTrack(output,editor,142);
    editor.tracks[0].at(0).offset=>int sourceIn;
    editor.durationFrames()=>int duration;
    Math.min(duration-1,((t-0.28)*duration/0.72)$int)$int=>int play;
    Math.max(0,play)$int=>play;
    if (editor.render(play,0,preview)) present(output,preview,16,8,144,81);
    output.line(59+12*play,140,59+12*play,170,255,225,164,255);
    int data[W*H*4];
    VectorImage labels;
    labels.create(W,H);
    labels.addText("BEFORE","Segoe UI",10,650,0,10,110,0xc0d5f3,1);
    labels.addText(t<0.28 ? "READY" : "AFTER","Segoe UI",10,650,0,10,148,0xc0d5f3,1);
    labels.addText("Source in  "+sourceIn,"Segoe UI",13,650,0,174,16,0xf5ebff,1);
    labels.addText("Duration  "+duration+" fr","Segoe UI",13,650,0,174,37,0xf5ebff,1);
    if (id==18) labels.addText("Cut  "+editor.tracks[0].at(1).start,"Segoe UI",13,650,0,174,58,0xf5ebff,1);
    ensure(labels.exportPixels(W,H,data) && output.composite(0,0,W,H,data,1.0),"show source and timeline measurements");
}

fun void retimeExample(RasterImage output,float t,int id) {
    blank(output);
    VideoTimeline editor;
    ensure(editor.create(W,H,24,1,1,1,0),"create the 24 fps destination timeline");
    RasterImage frames[6];
    for (0=>int i;i<frames.size();i++) {
        ensure(frames[i].create(W,H) && frames[i].fill(19+20*i,45,138-11*i,255),"build the source sequence");
        frames[i].fillCircle(36+49*i,90,25,244,198-10*i,133,255);
    }
    ensure(editor.sequence(frames)==0,"import the six source frames");
    -1=>int changed;
    if (id==24) VideoTimelineRetime.rate(editor,0,0,6,2.0,0)=>changed;
    if (id==25) VideoTimelineRetime.rate(editor,0,0,6,-1.0,0)=>changed;
    if (id==26) {
        KeyframeCurve mapping;
        ensure(mapping.add(0,0,"linear") && mapping.add(2.0/24,4,"linear") &&
            mapping.add(5.0/24,5,"linear"),"set the fast and slow sections of the time map");
        VideoTimelineRetime.curve(editor,0,mapping,6,0)=>changed;
    }
    if (id==27) VideoTimelineRetime.freeze(editor,0,2,6)=>changed;
    if (id==28) VideoTimelineRetime.convert(editor,0,0,6,12,1,0)=>changed;
    if (id==29) VideoTimelineRetime.remap(editor,0,[t,1+t,2+t,3+t,4+t],1)=>changed;
    ensure(changed>=0,"compute the output frames using the selected time operation");
    editor.sources[changed] @=> VideoTimelineSource result;
    Math.min(result.length-1,(result.length*t)$int)$int=>int cursor;
    present(output,result.frames[cursor%result.frames.size()],86,4,148,83);
    for (0=>int i;i<frames.size();i++) present(output,frames[i],75+37*i,100,34,19);
    222/result.length=>int width;
    for (0=>int i;i<result.length;i++) {
        present(output,result.frames[i%result.frames.size()],75+i*width,140,width-2,19);
        if (i==cursor) output.fillRect(75+i*width,162,width-2,3,242,225,164,255);
    }
    VectorImage labels;
    labels.create(W,H);
    labels.addText("SOURCE","Segoe UI",10,650,0,15,104,0xc0d5f3,1);
    labels.addText("OUTPUT","Segoe UI",10,650,0,15,144,0xc0d5f3,1);
    ensure(labels.exportPixels(W,H,rgba) && output.composite(0,0,W,H,rgba,1.0),"label source and remapped frame strips");
}

fun void projectExample(RasterImage output,float t,int id) {
    blank(output);
    RasterImage clip, preview;
    makeShot(clip,0.2+t*0.55,0);
    VideoTimeline editor, alternate;
    t>=0.35=>int applied;
    (id==2 && !applied ? 160 : W)=>int projectWidth;
    (id==2 && !applied ? 120 : H)=>int projectHeight;
    if (id!=1 || applied) ensure(editor.create(projectWidth,projectHeight,24,1,1,1,0),"create the video project");
    VectorImage labels;
    labels.create(W,H);
    if (id<=2) {
        if (editor.width>0) {
            89+(editor.width/5)=>int right;
            25+(editor.height/3)=>int bottom;
            output.fillRect(89,25,right-89,bottom-25,35,75,120,255);
            output.line(89,bottom,right,bottom,160,197,245,255);
            output.line(right,25,right,bottom,160,197,245,255);
            labels.addText(editor.width+" x "+editor.height+" px","Segoe UI",15,650,0,89,101,0xd8eaff,1);
            labels.addText("24 fps    "+editor.sources.size()+" sources","Segoe UI",13,650,0,89,128,0xbbd5f6,1);
        } else labels.addText("New project","Segoe UI",18,650,0,92,69,0xd8eaff,1);
    } else if (id==3 || id==9) {
        float samples[640];
        for (0=>int i;i<samples.size();i++)
            Math.sin(i*0.18)*Math.sin(pi*i/640)=>samples[i];
        AudioBuffer input;
        if (applied) {
            ensure(input.importSamples(48000,1,samples) && editor.sound.addAudio(input)==0,"import the mono source");
            if (id==9) ensure(editor.addAudioTrack(1)==0,"add a mono audio track");
            waveform(output,editor.sound.audio[0],58,75,0,243,181,137);
            labels.addText(id==9 ? "Audio track 1    Mono" : "Source 1    "+editor.sound.audio[0].frames()+" samples",
                "Segoe UI",15,650,0,20,24,0xd8eaff,1);
        }
    } else if (id==4 || id==6) {
        ensure(editor.still(clip,12)==0,"register the original video source");
        if (id==6 || !applied) present(output,editor.sources[0].frames[0],20,27,128,72);
        if (id==4) {
            labels.addText("Source bin","Segoe UI",14,650,0,18,8,0xd8eaff,1);
            if (applied) {
                editor.folder("Footage",-1)=>int folder;
                ensure(folder>=0 && editor.setFolder(0,folder),"move the source into the footage folder");
                present(output,editor.sources[0].frames[0],171,53,128,72);
                labels.addText(editor.folderNames[editor.folders[0]],"Segoe UI",14,650,0,171,32,0xd8eaff,1);
            }
        } else {
            labels.addText(editor.sources[0].frames[0].width()+" px original","Segoe UI",14,650,0,20,111,0xd8eaff,1);
            if (applied) {
                ensure(editor.makeProxy(0,80,45,1),"generate a quarter-width proxy");
                editor.sources[0].proxies[0] @=> RasterImage proxy;
                present(output,proxy,171,27,128,72);
                labels.addText(proxy.width()+" px proxy","Segoe UI",14,650,0,171,111,0xd8eaff,1);
            }
        }
    } else if (id==7) {
        (72*t)$int=>int position;
        output.line(22,99,297,99,101,153,227,255);
        for (0=>int i;i<4;i++) output.line(22+91*i,93,22+91*i,105,192,209,224,255);
        output.fillCircle(22+position*273/72,99,5,253,217,140,255);
        labels.addText("Frame "+position,"Segoe UI",17,650,0,33,49,0xd8eaff,1);
        labels.addText(""+((100*editor.timeAt(position))$int)/100.0+" s at 24 fps",
            "Segoe UI",16,650,0,155,49,0xd8eaff,1);
    } else {
        ensure(editor.addTrack()==0 && editor.still(clip,40)==0,"prepare the editable video track");
        (id==10 ? (8*t)$int : 0)=>int start;
        ensure(editor.place(0,0,3,start,8)==0,"place the initial region");
        if (id==13) {
            float samples[640];
            for (0=>int i;i<samples.size();i++) Math.sin(i*0.47)*Math.sin(pi*i/640)=>samples[i];
            AudioBuffer audio;
            ensure(audio.importSamples(48000,1,samples) && editor.sound.addAudio(audio)==0 &&
                editor.addAudioTrack(1)==0 && editor.sound.addRegion(0,0,0,0,samples.size())>=0 &&
                VideoTimelineEdit.link(editor,0,0,0,0,1) && VideoTimelineEdit.moveLinked(editor,1,(9*t)$int),
                "move the linked picture and audio regions together");
            editor.tracks[0].at(0).start=>start;
            editor.sound.tracks[0].selected().at(0).start=>int sampleStart;
            59+12*editor.frameAt(sampleStart/48000.0)=>int audioX;
            output.fillRect(59,145,244,26,32,49,72,255);
            output.fillRect(audioX,147,95,22,120,87,75,255);
            for (0=>int i;i<95;i++)
                output.line(audioX+i,158,audioX+i,158-(9*audio.sampleAt(i*640/95,0))$int,244,181,137,255);
            labels.addText(sampleStart+" samples","Segoe UI",13,650,0,168,61,0xd8eaff,1);
        }
        if (id==5 && applied) ensure(editor.place(0,0,3,11,8)==1,"place a second instance of the same source");
        if (id==8 && applied) ensure(editor.addTrack()==1,"add the second video track");
        if (id==14 && applied) ensure(editor.addMarker(5,5,1)==0,"add a point marker on frame five");
        drawEditTrack(output,editor,111);
        if (id==8 && editor.tracks.size()==2) output.fillRect(59,145,244,26,32,49,72,255);
        if (id==14 && editor.marks.size()) {
            59+12*editor.marks[0].first=>int x;
            output.line(x,96,x,140,253,217,140,255);
            output.fillCircle(x,96,5,253,217,140,255);
        }
        if (id==11 || id==12) {
            ensure(alternate.create(W,H,24,1,1,1,0) && alternate.addTrack()==0,"open a separate timeline");
            if (id==12 && applied) {
                ensure(alternate.nest(editor)==0 && alternate.place(0,0,2,1,4)==0 &&
                    alternate.render(1,0,preview),"render the nested timeline");
            }
            drawEditTrack(output,alternate,145);
            labels.addText((id==11 ? "Timeline B  " : "Parent  ")+alternate.durationFrames()+" fr",
                "Segoe UI",14,650,0,168,61,0xd8eaff,1);
        }
        if (!preview.loaded()) ensure(editor.render(start,0,preview),"render the placed source");
        present(output,preview,18,11,132,74);
        labels.addText(id==5 ? editor.sources.size()+" source" :
            (id==8 ? editor.tracks.size()+" video tracks" : "Start  "+start+" fr"),
            "Segoe UI",14,650,0,168,33,0xd8eaff,1);
    }
    ensure(labels.exportPixels(W,H,rgba) && output.composite(0,0,W,H,rgba,1.0),"show measurements from the current project");
}

fun void timeline(RasterImage output,float t,int id) {
    blank(output);
    RasterImage a,b,preview;
    makeShot(a,t,0);
    makeShot(b,t,1);
    VideoTimeline editor;
    ensure(editor.create(W,H,24,1,1,1,0) && editor.addTrack()==0 && editor.addTrack()==1,
        "open the editable video timeline");
    ensure(editor.still(a,40)==0 && editor.still(b,40)==1,"import the moving source footage");
    20=>int start;
    19=>int cut;
    ensure(editor.place(0,0,0,0,cut)==0 && editor.place(1,1,0,start,39-start)==0,
        "arrange two clips on the actual timeline");
    (36*t)$int=>int play;
    if (!editor.render(play,0,preview)) copy(preview,a);
    present(output,preview,70,6,180,101);
    for (0=>int i;i<editor.tracks.size();i++) {
        113+17*i=>int y;
        output.fillRect(12,y,296,14,30,44,69,255);
        for (auto region : editor.tracks[i].regions) {
            16+region.start*7=>int x;
            output.fillRect(x,y+1,region.length*7-1,12,i==0 ? 123 : 230,i==0 ? 174 : 133,i==0 ? 242 : 186,255);
            for (0=>int mark;mark<region.length;3 +=> mark)
                output.fillRect(x+mark*7,y+3,4,8,56,83,115,255);
        }
    }
    output.line(16+play*7,110,16+play*7,172,251,225,164,255);
    soundTrack(output,t,id);
}

fun void synchronize(RasterImage output,float t,int id) {
    blank(output);
    VectorImage labels;
    labels.create(W,H);
    if (id==22) {
        RasterImage a,b,played;
        makeShot(a,t,0);
        makeShot(b,t,1);
        VideoTimeline edit;
        ensure(edit.create(W,H,24,1,1,1,0) && edit.addTrack()==0 &&
            edit.still(a,15)==0 && edit.still(b,15)==1 &&
            VideoTimelineSync.cameras(edit,0,[0,1],[0,2],[0,4],12),"align camera sources to a common timeline");
        Math.min(11,(12*t)$int)$int=>int cursor;
        ensure(edit.render(cursor,0,played),"render the active synchronized camera");
        present(output,played,18,14,145,82);
        drawEditTrack(output,edit,125);
        output.line(59+cursor*12,121,59+cursor*12,154,255,225,164,255);
        labels.addText("Camera "+(cursor<4 ? "A" : "B"),"Segoe UI",15,650,0,179,34,0xd8eaff,1);
        labels.addText("B starts at source "+edit.tracks[0].at(1).offset,
            "Segoe UI",11,650,0,179,61,0xd8eaff,1);
    } else {
        float a[320],b[320],aligned[320];
        49=>int delay;
        for (0=>int i;i<a.size();i++) {
            if (i>=60 && i<151) Math.sin(i*0.42)*Math.sin(pi*(i-60)/91)=>a[i];
            if (i>=delay) a[i-delay]=>b[i];
        }
        AudioBuffer reference,camera,match;
        int lag[1];
        ensure(reference.importSamples(8000,1,a) && camera.importSamples(8000,1,b) &&
            VideoTimelineSync.audioLag(reference,camera,0,60,91,57,0.99,lag) && lag[0]==delay,
            "measure the shared audio event on both recordings");
        (t>=0.48 ? lag[0] : 0)=>int shift;
        for (0=>int i;i<aligned.size()-shift;i++) b[i+shift]=>aligned[i];
        ensure(match.importSamples(8000,1,aligned),"realign the camera samples");
        waveform(output,reference,40,47,0,158,181,231);
        waveform(output,match,104,47,0,242,160,197);
        labels.addText("Camera A","Segoe UI",13,650,0,20,19,0xd8eaff,1);
        labels.addText("Camera B","Segoe UI",13,650,0,20,89,0xd8eaff,1);
        if (shift) labels.addText("Measured lag  "+lag[0]+" samples","Segoe UI",13,650,0,105,154,0xd8eaff,1);
    }
    ensure(labels.exportPixels(W,H,rgba) && output.composite(0,0,W,H,rgba,1.0),"show the measured camera alignment");
}
fun void comparison(RasterImage output,RasterImage before,RasterImage after,float t) {
    int a[W*H*4];
    int b[W*H*4];
    ensure(before.exportPixels(a) && after.exportPixels(b),"read both stages of the frame process");
    (W*t)$int=>int edge;
    for (0=>int y;y<H;y++) for (edge=>int x;x<W;x++) {
        4*(y*W+x)=>int at;
        for (0=>int c;c<4;c++) a[at+c]=>b[at+c];
    }
    ensure(output.importPixels(W,H,b),"preview the processing sweep");
    if (edge>0 && edge<W) output.line(edge,0,edge,H-1,249,223,171,255);
}

fun void components(RasterImage output,float t) {
    blank(output);
    [0.85,0.12+0.58*t,0.72-0.64*t] @=> float rgb[];
    float hsv[3];
    ensure(MediaColor.convertColor(0,2,rgb,hsv),"convert the animated input swatch from RGB to HSV");
    output.fillRect(22,27,83,120,byte(255*rgb[0]),byte(255*rgb[1]),byte(255*rgb[2]),255);
    VectorImage labels;
    labels.create(W,H);
    ["R","G","B","H","S","V"] @=> string names[];
    for (0=>int i;i<6;i++) {
        19+25*i=>int y;
        (i<3 ? rgb[i] : (i==3 ? hsv[0]/360.0 : hsv[i-3]))=>float value;
        labels.addText(names[i],"Segoe UI",13,650,0,124,y,0xe2edff,1);
        output.fillRect(150,y+4,139,8,31,53,80,255);
        output.fillRect(150,y+4,Math.max(1,139*value)$int,8,
            i<3 ? 120 : 227,i<3 ? 185 : 152,206,255);
    }
    ensure(labels.exportPixels(W,H,rgba) && output.composite(0,0,W,H,rgba,1.0),"show measured color components");
}

fun void trackingTarget(RasterImage frame,int x,int y) {
    blank(frame);
    frame.fillRect(x,y,48,35,248,172,102,255);
    frame.fillCircle(x+10,y+10,6,118,52,105,255);
    frame.fillRect(x+29,y+9,11,15,235,219,182,255);
}

fun void trackMotion(RasterImage output,float t) {
    RasterImage source;
    trackingTarget(source,135,72);
    VideoFrameMotion motion;
    int delta[2];
    (15*t)$int=>int dx;
    (8*Math.sin(pi*t))$int=>int dy;
    trackingTarget(output,135+dx,72+dy);
    ensure(motion.start(source,138,75,12,12,16) && motion.track(output,delta) &&
        delta[0]==dx && delta[1]==dy,
        "track the target in the shifted frame");
    output.line(135,68,181,68,105,149,190,255);
    output.line(135,111,181,111,105,149,190,255);
    133+delta[0]=>int x;
    70+delta[1]=>int y;
    output.line(x,y,x+51,y,247,233,163,255);
    output.line(x,y+38,x+51,y+38,247,233,163,255);
    output.line(x,y,x,y+38,247,233,163,255);
    output.line(x+51,y,x+51,y+38,247,233,163,255);
    VectorImage labels;
    labels.create(W,H);
    labels.addText("Tracked offset  "+delta[0]+", "+delta[1]+" px","Segoe UI",15,650,0,64,129,0xe2edff,1);
    ensure(labels.exportPixels(W,H,rgba) && output.composite(0,0,W,H,rgba,1.0),"show the measured translation");
}

fun void texturePlane(RasterImage output,RasterImage source,int left,float skew) {
    int input[W*H*4];
    int pixels[131*113*4];
    ensure(source.exportPixels(input),"read the independent texture pixels");
    for (0=>int y;y<113;y++) for (0=>int x;x<131;x++) {
        x/130.0=>float u;
        (y-14-skew*(u-0.5))/83=>float v;
        if (v<0 || v>=1) continue;
        4*(x+y*131)=>int at;
        4*((u*(W-1))$int+(v*H)$int*W)=>int sourcePixel;
        for (0=>int c;c<4;c++) input[sourcePixel+c]=>pixels[at+c];
    }
    ensure(output.composite(left,51,131,113,pixels,1.0),"project the video texture onto its own plane");
    for (0=>int edge;edge<2;edge++) {
        65-(skew/2)$int+83*edge=>int startY;
        output.line(left,startY,left+130,startY+(skew)$int,214,224,255,255);
    }
}

fun void transitions(RasterImage output,float t,int id) {
    RasterImage a,b,processed;
    makeShot(a,t,0);
    makeShot(b,t,1);
    if (id==38) {
        VideoTimeline editor;
        ensure(editor.create(W,H,24,1,1,1,0) && editor.still(a,6)==0 && editor.still(b,6)==1,
            "register the input clips");
        VideoTimelineComposite.transition(editor,0,1,-1,0,2,0,3,0,0,0)=>int transition;
        ensure(transition>=0,"associate source clips and offsets with the transition");
        blank(output);
        present(output,a,9,13,91,51);
        present(output,b,9,100,91,51);
        present(output,editor.sources[transition].frames[Math.min(2,(3*t)$int)$int],137,49,166,93);
        output.line(102,38,132,89,181,173,246,255);
        output.line(102,125,132,89,181,173,246,255);
    } else if (id==31 || id==32) {
        ensure(VideoFrameComposite.transition(a,b,null,id==32 ? 1 : 0,t,0,0,output),"apply the animated video transition");
    } else if (id==33) {
        blank(output);
        present(output,a,57,9,65,36);
        present(output,b,199,9,65,36);
        output.line(89,45,79,63,185,173,246,255);
        output.line(231,45,241,63,185,173,246,255);
        texturePlane(output,a,14,26*Math.sin(pi*t));
        texturePlane(output,b,174,-26*Math.sin(pi*t));
    } else if (id==37) {
        ensure(VideoFrameComposite.transform(a,output,0,0,0.12*t,1+0.8*t),"zoom the moving source around the frame center");
    } else {
        copy(output,a);
        ensure(VideoFrameComposite.overlay(output,b,id==36 ? (145*t)$int : 12,25,
            id==35 ? 297 : 140,id==35 ? 133 : 83,0.15+0.85*t,id==35 ? 2 : 0),"composite the moving footage layer");
    }
}

class WarmVideoEffect extends VideoFrameEffect {
    fun int process(RasterImage image,float timeValue) {
        return VideoFrameComposite.grade(image,image,6,[0.25+0.3*timeValue]);
    }
}

class LiftVideoEffect extends VideoFrameEffect {
    fun int process(RasterImage image,float timeValue) {
        return VideoFrameComposite.grade(image,image,0,[0.3*timeValue]);
    }
}

fun void grading(RasterImage output,float t,int id) {
    RasterImage source,changed;
    makeShot(source,0.25+0.5*t,0);
    if (id==39 || id==40)
        ensure(VideoFrameComposite.grade(source,changed,id==40 ? 6 : 0,[0.36*t]),"apply the animated grade");
    else if (id==41)
        ensure(VideoFrameColor.chroma(source,changed,null,0,0,1.0-t),"adjust source saturation");
    else if (id==42) {
        float table[256];
        ensure(MediaCurve.buildLUT([0.0,0.5,1.0],[0.0,0.5+0.38*t,1.0],0,1,1,table) &&
            VideoFrameColor.curves(source,changed,null,table),"map pixels through the animated RGB curve");
    }
    else if (id==43)
        ensure(VideoFrameColor.toneRanges(source,changed,null,0.7*t,0.0,0.0),"lift the low tonal range");
    else if (id==44) {
        RasterLUT lut;
        ensure(lut.set(1,2,[t,0.7*t,0.32*t,1.0-0.8*t,1.0-0.3*t,1.0]) &&
            VideoFrameColor.lut(source,changed,null,lut),"grade the frame through an animated 1D lookup table");
    }
    else if (id==47)
        ensure(VideoFrameEffects.blur(source,changed,null,0,2+(t*11)$int,1,[3.0]),"show the rising Gaussian radius");
    else if (id==48)
        ensure(VideoFrameEffects.detail(source,changed,null,0,1,1,0.15+1.5*t),"sharpen the structure in the footage");
    else if (id==49)
        ensure(VideoFrameEffects.noise(source,changed,null,0,11+(t*23)$int,0.5*t),"introduce grain into the moving frame");
    else if (id==50)
        ensure(VideoFrameEffects.aberration(source,changed,10*t),"separate the color channels");
    else if (id==51)
        ensure(VideoFrameComposite.transform(source,changed,0,0,0,1.0+t),"expand about the frame center");
    else if (id==52) {
        copy(changed,source);
        [160.0,90.0,137.0,12.0*t,27.0] @=> float options[];
        ensure(changed.distortGeometry(4,options,1,1),"displace frame samples through the ripple field");
    } else if (id==45 || id==63) {
        RasterImage processed;
        ensure(VideoFrameComposite.grade(source,processed,6,[0.27]),"prepare the masked color treatment");
        float mask[W*H];
        for (0=>int y;y<H;y++) for (0=>int x;x<W;x++) {
            (x-320*t)=>float dx;
            (y-78)=>float dy;
            Math.max(0,1-(dx*dx+dy*dy)/8300)=>mask[y*W+x];
        }
        ensure(VideoFrameGraphics.maskedEffect(source,processed,mask,changed),"apply the grade inside the moving mask");
    } else if (id==90) {
        VideoFrameChain chain;
        WarmVideoEffect warm;
        LiftVideoEffect lift;
        ensure(chain.add(warm)==0 && chain.add(lift)==1 && chain.render(source,t,changed),
            "process the warm grade and exposure in order");
    } else if (id==53) {
        for (0=>int x;x<W;x++) source.fillRect(x,120,1,60,255*x/W,185*x/W,115*x/W,255);
        VideoFrameColor.coverage(source,null) @=> float full[];
        ensure(changed.copyFrom(source,1) &&
            changed.adjustTone(full,7,[2.0+Math.floor(4*(1-t))]),"reduce the visible gradient to discrete tone steps");
    } else if (id==54 || id==55) {
        if (id==54) ensure(history.process(source,changed,2,6,0),"hold every sixth input frame");
        else {
            RasterImage flickering;
            ensure(VideoFrameComposite.grade(source,flickering,0,[Math.floor(t*7)$int%2 ? 0.21 : -0.21]) &&
                history.deflicker(flickering,changed,0.14,1),"smooth alternating input exposure");
            copy(source,flickering);
        }
    } else {
        KeyframeCurve exposure;
        ensure(exposure.add(0,0,"linear") && exposure.add(1,0.48,"linear") &&
            VideoFrameComposite.grade(source,changed,0,[exposure.valueAt(t)]),"interpolate the applied exposure between keys");
    }
    comparison(output,source,changed,t);
}

fun void matte(RasterImage output,float t,int id) {
    RasterImage source,result;
    makeShot(output,t,1);
    ensure(source.create(W,H) && source.fill(0,id==57 ? 255 : 0,0,255),"create the procedural screen plate");
    (47+222*t)$int=>int x;
    source.fillCircle(x,70,37,240,92,155,255);
    source.fillCircle(x-8,61,17,255,190,144,255);
    source.fillRect(x-25,93,47,26,125,75,208,255);
    if (id==57 || id==58) {
        ensure(VideoFrameMatte.key(source,result,id==57,0,id==57 ? 255 : 0,0,0.19,0.14,0),"key out the generated background");
    } else if (id==60) {
        VectorImage shape;
        shape.create(W,H);
        shape.addCircle(x,82,10+70*t,0xffffff,1);
        ensure(VideoFrameMatte.animated(source,result,shape,t),"apply the moving vector matte");
    } else {
        float mask[W*H];
        for (0=>int y;y<H;y++) for (0=>int j;j<W;j++) {
            j-x=>float dx;
            y-79=>float dy;
            Math.min(1,Math.max(0,(67*67-dx*dx-dy*dy)/900))=>mask[y*W+j];
        }
        ensure(VideoFrameMatte.apply(source,result,mask),"apply per-pixel coverage");
    }
    ensure(result.exportPixels(rgba) && output.composite(0,0,W,H,rgba,1.0),"show the composite while pulled through the matte");
}

fun void graphics(RasterImage output,float t,int id,string prefix) {
    if (id==74) {
        RasterImage solid;
        VectorImage labels;
        blank(output);
        ensure(solid.create(W,H) && solid.fill(30+(80*t)$int,60+(40*t)$int,165,255),
            "generate a uniform color frame");
        present(output,solid,58,18,204,115);
        labels.create(W,H);
        labels.addText("RGB  "+solid.pixelAt(0,0,0)+", "+solid.pixelAt(0,0,1)+", "+solid.pixelAt(0,0,2),
            "Segoe UI",15,650,0,80,147,0xd8eaff,1);
        ensure(labels.exportPixels(W,H,rgba) && output.composite(0,0,W,H,rgba,1.0),"show the generated pixels");
        return;
    }
    makeShot(output,t,1);
    VectorImage graphic;
    graphic.create(W,H);
    if (id==64 || id==65 || id==66 || id==75) {
        (20+47*t)=>float x;
        graphic.addRect(x,104,181,43,0x211b46,0.82);
        if (id==65) graphic.addCircle(x+27,123,8+11*t,0xfee090,1);
        (id==75 ? VideoFrameGraphics.counter((72*t)$int,24,0,0) : "Night crossing")=>string title;
        graphic.addText(title,id==64 && t>0.42 ? "Georgia" : "Segoe UI",id==64 ? 16+9*t : 22.0,
            700,id==64 && t>0.42,x+39,109,0xf5ebff,1);
        ensure(VideoFrameGraphics.vectorOverlay(output,graphic,t,0,0,W,H,id==66 ? t : 1.0),"move the rendered graphic over the footage");
    } else {
        VectorImage caption;
        caption.create(178,29);
        caption.addRect(0,0,178,29,0x161933,0.92);
        "Crossing the valley"=>string content;
        0=>int startMs;
        2500=>int endMs;
        if (id==69) {
            prefix+"subtitles.srt"=>string path;
            (t<0.46 ? 0 : 1)=>int cueIndex;
            ensure(SubtitleIO.count(path)==2,"read the timecoded cues from the SRT file");
            SubtitleIO.text(path,cueIndex)=>content;
            (1000*SubtitleIO.startTime(path,cueIndex))$int=>startMs;
            (1000*SubtitleIO.endTime(path,cueIndex))$int=>endMs;
        }
        caption.addText(content,"Segoe UI",15,600,0,8,7,0xffffff,1);
        VideoCaptionCue cue;
        ensure(cue.configure(startMs,endMs,caption,id==68 ? 18+(103*t)$int : 71,
            id==68 ? 49+(81*t)$int : 128,178,29) &&
            VideoCaptionCue.render([cue],(2499*t)$int,output,output),"render the active cue at its layout position");
    }
}

fun void prepareExports(int id,string prefix,VideoTimeline output,string names[]) {
    VideoTimeline source;
    RasterImage frames[4];
    for (0=>int i;i<4;i++) makeShot(frames[i],0.1+0.25*i,i>=2);
    ensure(source.create(W,H,4,1,1,1,0) && source.addTrack()==0 &&
        source.sequence(frames)==0 && source.place(0,0,0,0,4)==0 &&
        output.create(W,H,4,1,1,1,0),"prepare the source and verify destinations independently");
    prefix+"timeline.mkv"=>string original;
    if (id==21) {
        float samples[8000];
        for (0=>int i;i<samples.size();i++) Math.sin(i*0.14)*Math.sin(pi*i/8000)=>samples[i];
        AudioBuffer linked;
        ensure(linked.importSamples(8000,1,samples) &&
            VideoTimelineExport.movie(source,0,4,linked,original) &&
            VideoIO.extractAudio(original,prefix+"sound.wav",0) && output.video(original,0,4)==0,
            "export picture and audio together, then extract the embedded audio track");
        names << "Picture + audio";
    } else if (id==88) {
        ensure(VideoTimelineExport.images(source,0,3,prefix+"frame-",1,2,".png",0)==3,"export three numbered PNGs");
        for (0=>int i;i<3;i++) {
            "frame-0"+(i+1)+".png"=>string name;
            RasterImage image;
            ensure(image.load(prefix+name) && output.still(image,1)==i,"read back the exported PNG");
            names << name;
        }
    } else if (id==84 || id==95) {
        prefix+"a.mkv"=>string first;
        prefix+"b.mkv"=>string next;
        if (id==95) ensure(VideoTimelineBatch.movies(source,[0,2],[2,2],null,[first,next])==2,
            "finish both queued renders");
        else {
            VideoTimeline independent;
            ensure(independent.create(W,H,4,1,1,1,0) && independent.addTrack()==0 &&
                independent.sequence([frames[2],frames[3]])==0 && independent.place(0,0,0,0,2)==0 &&
                VideoTimelineExport.movie(source,0,4,null,first) &&
                VideoTimelineExport.movie(independent,0,2,null,next),"export the two independent sequences");
        }
        ensure(output.video(first,0,id==95 ? 2 : 4)==0 && output.video(next,0,2)==1,
            "decode both completed exports");
        names << "a.mkv" << "b.mkv";
    } else {
        ensure(VideoTimelineExport.movie(source,0,4,null,original),"export the entire source timeline");
        if (id==85 || id==86) {
            prefix+"encoded.mp4"=>string encoded;
            ensure(VideoIO.transcodeControlled(original,encoded,160,90,"h264",22,0,2,0) &&
                output.video(encoded,0,4)==0,"encode and decode the H.264 output");
            names << (id==85 ? "H.264   MP4" : "2 encoder threads");
        } else if (id==94) {
            prefix+"backup.mkv"=>string backup;
            ensure(MediaFileState.backup(original,backup,0) && output.video(original,0,4)==0 &&
                output.video(backup,0,4)==1,"read the original and its backup");
            names << "Original" << "Backup";
        } else {
            ensure(output.video(original,0,4)==0,"decode the exported timeline");
            names << "timeline.mkv";
        }
    }
}

fun void exportFlow(RasterImage output,float t,VideoTimeline files,string names[],AudioBuffer separate) {
    blank(output);
    VectorImage labels;
    labels.create(W,H);
    (separate.loaded() ? 2 : names.size())=>int columns;
    285/columns=>int width;
    for (0=>int item;item<names.size();item++) {
        17+item*width=>int x;
        files.sources[item] @=> VideoTimelineSource source;
        0.22+0.17*item=>float reveal;
        output.fillRect(x,57,width-9,(width-9)*9/16,30,49,76,255);
        if (t>=reveal) {
            Math.min(source.length-1,((t-reveal)*7)$int)$int=>int index;
            present(output,source.frames[index],x,57,width-9,(width-9)*9/16);
            labels.addText(source.length+" fr","Segoe UI",13,650,0,x,38,0xc0d5f3,1);
        }
        labels.addText(names[item],"Segoe UI",13,650,0,x,17,0xe2edff,1);
    }
    if (separate.loaded() && t>0.42) {
        160=>int x;
        output.fillRect(x,57,142,78,30,49,76,255);
        for (0=>int i;i<140;i++)
            output.line(x+i,95,x+i,95-(34*separate.sampleAt(i*separate.frames()/140,0))$int,243,181,137,255);
        labels.addText("sound.wav","Segoe UI",13,650,0,x,17,0xe2edff,1);
        labels.addText(separate.frames()+" samples","Segoe UI",13,650,0,x,38,0xc0d5f3,1);
    }
    ensure(labels.exportPixels(W,H,rgba) && output.composite(0,0,W,H,rgba,1.0),"show the actual exported media");
}

class CountedVideoEffect extends VideoFrameEffect {
    int calls;
    fun int process(RasterImage image,float timeValue) {
        calls++;
        return image.fillRect(40,28,240,116,95,147,225,255);
    }
}

fun void cacheExample(RasterImage output,float t) {
    blank(output);
    RasterImage source, cached;
    makeShot(source,0.3,1);
    VideoFrameChain chain;
    CountedVideoEffect effect;
    ensure(chain.add(effect)==0,"install the counted frame effect");
    Math.min(3,(4*t)$int)$int=>int request;
    for (0=>int i;i<request;i++) ensure(chain.renderCached(source,5,0.25,1,cached),"request the same processed frame again");
    present(output,source,15,34,136,76);
    if (request) present(output,cached,169,34,136,76);
    VectorImage labels;
    labels.create(W,H);
    labels.addText("Requests  "+request,"Segoe UI",15,650,0,20,127,0xe2edff,1);
    labels.addText("Effect runs  "+effect.calls,"Segoe UI",15,650,0,169,127,0xe2edff,1);
    labels.addText("Cached frames  "+chain.cache.entryCount(),"Segoe UI",12,650,0,169,150,0xbbd5f6,1);
    ensure(labels.exportPixels(W,H,rgba) && output.composite(0,0,W,H,rgba,1.0),"show requests and actual processing work");
}

ensure(me.args()==2,"provide a video family and output prefix");
Std.atoi(me.arg(0))=>int id;
if (id==69) {
    FileIO subtitles;
    ensure(subtitles.open(me.arg(1)+"subtitles.srt",FileIO.WRITE),"open the SRT fixture");
    subtitles <= "1\n00:00:00,000 --> 00:00:01,150\nAcross the salt flats\n\n"
              <= "2\n00:00:01,150 --> 00:00:02,500\nInto the violet city\n";
    subtitles.close();
}
VideoTimeline exported;
string names[0];
AudioBuffer separate;
if (id==21 || (id>=83 && id<=88) || id==94 || id==95) prepareExports(id,me.arg(1),exported,names);
if (id==21) ensure(separate.load(me.arg(1)+"sound.wav"),"read back the extracted audio");
if (id==87) {
    float samples[8000];
    for (0=>int i;i<samples.size();i++)
        0.8*Math.sin(i*0.19)*Math.sin(pi*i/8000)=>samples[i];
    AudioBuffer source;
    string path;
    me.arg(1)+"sound.wav"=>path;
    ensure(source.importSamples(8000,1,samples) && source.save(path) && separate.load(path),
        "write and read back the separate WAV");
}
VideoWriter movie;
ensure(movie.open(me.arg(1)+"result.mkv",W,H,12),"open the video editing recorder");
int pixels[W*H*4];
for (0=>int i;i<30;i++) {
    i/29.0=>float t;
    RasterImage output;
    if (id<=14) projectExample(output,t,id);
    else if (id>=15 && id<=20) editExample(output,t,id);
    else if (id==21) exportFlow(output,t,exported,names,separate);
    else if (id==22 || id==23) synchronize(output,t,id);
    else if (id>=24 && id<=29) retimeExample(output,t,id);
    else if (id==30 || (id>=77 && id<=82)) timeline(output,t,id);
    else if (id<=38) transitions(output,t,id);
    else if (id==46) components(output,t);
    else if ((id>=39 && id<=55) || id==63 || id==90 || id==91) grading(output,t,id);
    else if (id<=60) matte(output,t,id);
    else if (id==61) trackMotion(output,t);
    else if (id<=75) graphics(output,t,id,me.arg(1));
    else if (id==93) cacheExample(output,t);
    else exportFlow(output,t,exported,names,separate);
    ensure(output.exportPixels(pixels) && movie.appendFrame(pixels),"record the active edit");
}
ensure(movie.finish(),"finish the editorial workflow clip");
<<< "production canvas",W,H,"frames",30 >>>;

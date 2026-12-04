// Captures instrumented example state while leaving the examples unchanged.
@import "RasterIO";
@import "AudioIO";
@import "MidiFileIO";
@import "VectorIO";
@import "ModelIO";
@import "TextIO";
@import "../../tools/multimedia/video/VideoTimeline.ck";
@import "../../tools/multimedia/midi/MediaTimelineSession.ck";
@import "../../tools/multimedia/audio/AudioWaveProject.ck";
@import "../../tools/multimedia/midi/MediaTimelineMixer.ck";
@import "../../tools/multimedia/midi/MediaAutomationLane.ck";

public class ShowreelCapture {
    string prefix;
    int count;
    int previousPixels;
    string previousMixer;
    string action;
    int timelineExtent;

    fun void frame(RasterImage image) {
        if (image.width() < 1 || image.height() < 1 || count >= 60) return;
        image.width() => int width;
        image.height() => int height;
        if (width * height > 1048576) return;
        int pixels[width*height*4];
        if (!image.exportPixels(pixels)) return;
        raster(width,height,pixels);
    }

    fun void raster(int width, int height, int pixels[]) {
        RasterImage scaled;
        if (!scaled.importPixels(width,height,pixels)) return;
        Math.min(320.0/width,180.0/height) => float scale;
        Math.max(1,Math.round(width*scale)) $ int => int viewW;
        Math.max(1,Math.round(height*scale)) $ int => int viewH;
        if (!scaled.resize(viewW,viewH)) return;
        int data[viewW*viewH*4];
        if (!scaled.exportPixels(data)) return;
        RasterImage canvas;
        if (!canvas.create(320,180) || !canvas.fill(11,21,40,255)) return;
        31*width+height => int signature;
        for (0=>int i;i<pixels.size();i++) (signature*31+pixels[i])%2147483629=>signature;
        if (count && signature==previousPixels) return;
        if (!canvas.composite((320-viewW)/2,(180-viewH)/2,viewW,viewH,data,1.0)) return;
        signature=>previousPixels;
        save(canvas);
    }

    fun void save(RasterImage canvas) {
        if (action.length()) {
            RasterImage plotted;
            int data[320*151*4];
            int captionPixels[320*180*4];
            VectorImage annotation;
            if (plotted.copyFrom(canvas,1) && plotted.resize(320,151) && plotted.exportPixels(data) &&
                canvas.fill(11,21,40,255) && canvas.composite(0,27,320,151,data,1.0) &&
                annotation.create(320,180)) {
                (action.length()>48 ? action.substring(0,45)+"..." : action)=>string caption;
                annotation.addText(caption,"Segoe UI",11,650,0,9,7,0xe2edff,1);
                if (annotation.exportPixels(320,180,captionPixels))
                    canvas.composite(0,0,320,180,captionPixels,1.0);
            }
        }
        if (count < 60 && canvas.save(prefix+"step-"+count+".png")) count++;
    }

    fun void frame(RasterLayers layers) {
        RasterImage image;
        int offset[2];
        if (layers.renderFit(image,offset,0)) frame(image);
    }

    fun void frame(VectorImage image) {
        int pixels[320*180*4];
        if (image.exportPixels(320,180,pixels)) raster(320,180,pixels);
    }

    fun void motion(VectorImage image) {
        image.durationSeconds()=>float length;
        if (!(length>0)) return;
        int pixels[160*90*4];
        for (0=>int i;i<32;i++) {
            if (image.exportPixelsAt(160,90,length*i/31.0,pixels))
                raster(160,90,pixels);
        }
    }

    fun void frame(TextDocument doc) {
        int pixels[320*180*4];
        if (doc.exportPixels(320,180,0xffffff,pixels)) raster(320,180,pixels);
    }

    fun void frame(TextFolio folio) {
        if (folio.pages()<1) return;
        TextDocument body;
        TextPage page;
        if (!folio.getPage(0,body,page)) return;
        page.width()=>int width;
        page.height()=>int height;
        if (width<1 || height<1 || width*height>1048576) return;
        int pixels[width*height*4];
        if (folio.exportPages(0,-1,0,0,pixels)) raster(width,height,pixels);
    }

    fun void frame(VideoTimeline timeline) {
        RasterImage current;
        if (timeline.render(0,0,current)) frame(current);
    }

    fun void motion(VideoTimeline timeline) {
        timeline.durationFrames() => int length;
        if (length <= 1) return;
        0 => int prior;
        for (1 => int i; i < 24; i++) {
            i*(length-1)/23 => int index;
            if (index == prior) continue;
            index => prior;
            RasterImage current;
            if (timeline.render(index,0,current)) frame(current);
        }
    }

    fun void frame(AudioBuffer buffer) {
        buffer.frames() => int size;
        if (size < 1 || buffer.channels() < 1) return;
        RasterImage canvas;
        canvas.create(320,180);
        canvas.fill(11,21,40,255);
        Math.min(buffer.channels(),2)$int=>int channels;
        for (0=>int channel;channel<channels;channel++) {
            180/channels=>int lane;
            lane/2+channel*lane=>int center;
            canvas.line(10,center,310,center,81,91,110,255);
            if (size<=24) {
                300/size=>int width;
                for (0=>int i;i<size;i++) {
                    (buffer.sampleAt(i,channel)*(lane/2-9))$int=>int value;
                    canvas.fillRect(10+i*width,center-Math.max(0,value)$int,width-3,
                        Math.max(1,Math.abs(value))$int,253,186,116,255);
                }
                continue;
            }
            for (0 => int x; x<300; x++) {
                x*size/300 => int first;
                Math.max(first+1,(x+1)*size/300)$int=>int last;
                0.0 => float lo => float hi;
                for (first => int i; i<last; (1+(last-first)/64) +=> i) {
                    buffer.sampleAt(i,channel) => float a;
                    Math.min(lo,a) => lo;
                    Math.max(hi,a) => hi;
                }
                canvas.line(10+x,center-(hi*(lane/2-8))$int,10+x,center-(lo*(lane/2-8))$int,
                    253,186,116,255);
            }
        }
        save(canvas);
    }

    fun void frame(AudioWaveProject project) {
        if (project.rate<1) return;
        RasterImage canvas;
        canvas.create(320,180);
        canvas.fill(11,21,40,255);
        1=>int endFrame;
        for (auto track : project.tracks)
            for (auto clip : track.clips) Math.max(endFrame,clip.start+clip.audio.frames())$int=>endFrame;
        for (0=>int i;i<Math.min(project.tracks.size(),6);i++) {
            12+27*i=>int y;
            canvas.fillRect(12,y,296,23,29,53,78,255);
            for (auto clip : project.tracks[i].clips) {
                12+296*clip.start/endFrame=>int x;
                Math.max(1,296*clip.audio.frames()/endFrame)$int=>int width;
                for (0=>int j;j<width;j++) {
                    clip.audio.sampleAt(j*clip.audio.frames()/width,0)=>float sample;
                    canvas.line(x+j,y+11,x+j,y+11-(10*sample)$int,253,186,116,255);
                }
            }
        }
        save(canvas);
    }

    fun void frame(MediaTimelineMixer mixer) {
        if (!mixer.strips.size()) return;
        if (mixer.strips.size()==1 && mixer.strips[0].automation.count()) {
            frame(mixer.strips[0].automation);
            return;
        }
        ""=>string state;
        for (auto strip : mixer.strips)
            for (float coefficient : [strip.matrix[0].gain(),strip.matrix[1].gain(),
                                      strip.matrix[2].gain(),strip.matrix[3].gain()])
                state + "|" + coefficient => state;
        for (auto route : mixer.routes)
            state + "|" + route.from + ":" + route.sourceChannel + ">" + route.to + ":" + route.targetChannel => state;
        if (state==previousMixer) return;
        RasterImage canvas;
        VectorImage labels;
        canvas.create(320,180);
        canvas.fill(11,21,40,255);
        labels.create(320,180);
        ["TRACK","AUX","GROUP","MASTER","MONITOR"] @=> string roles[];
        Math.min(5,mixer.strips.size())$int=>int visible;
        for (0=>int i;i<visible;i++) {
            12+61*i=>int x;
            mixer.strips[i] @=> MediaMixerStrip strip;
            canvas.fillRect(x,36,51,114,29,53,78,255);
            for (0=>int lane;lane<2;lane++) {
                Math.min(1,Math.fabs(strip.matrix[lane].gain())+Math.fabs(strip.matrix[lane+2].gain()))=>float level;
                (83*level)$int=>int height;
                if (height>0) canvas.fillRect(x+8+lane*19,136-height,13,height,134,239,172,255);
            }
            labels.addText(roles[strip.role],"Segoe UI",8,650,0,x+1,152,0xc0d5f3,1);
        }
        for (auto route : mixer.routes) {
            if (route.from>=visible || route.to>=visible) continue;
            24+route.sourceChannel*11=>int y;
            36+61*route.from=>int start;
            36+61*route.to=>int end;
            canvas.line(start,43,start,y,249,193,113,255);
            canvas.line(start,y,end,y,249,193,113,255);
            canvas.line(end,y,end,43,249,193,113,255);
            canvas.fillCircle(end,42,3,249,193,113,255);
        }
        int pixels[320*180*4];
        if (labels.exportPixels(320,180,pixels) && canvas.composite(0,0,320,180,pixels,1)) {
            save(canvas);
            state=>previousMixer;
        }
    }

    fun void frame(MediaAutomationLane lane) {
        frame(lane.curve);
    }

    fun void frame(KeyframeCurve curve) {
        if (!curve.count()) return;
        curve.keyTime(0)=>float beginTime;
        Math.max(beginTime+0.000001,curve.keyTime(curve.count()-1))=>float endTime;
        1.0=>float peak;
        for (0=>int i;i<curve.count();i++) Math.max(peak,Math.fabs(curve.keyValue(i)))=>peak;
        RasterImage canvas;
        canvas.create(320,180);
        canvas.fill(11,21,40,255);
        canvas.line(15,100,305,100,68,88,121,255);
        100-(60*curve.valueAt(beginTime)/peak)$int=>int prev;
        for (0=>int x;x<=288;x++) {
            beginTime+(endTime-beginTime)*x/288=>float at;
            100-(60*curve.valueAt(at)/peak)$int=>int y;
            canvas.line(15+x,prev,16+x,y,144,236,191,255);
            y=>prev;
        }
        for (0=>int i;i<curve.count();i++) {
            15+(288*(curve.keyTime(i)-beginTime)/(endTime-beginTime))$int=>int x;
            100-(60*curve.keyValue(i)/peak)$int=>int y;
            canvas.fillCircle(x,y,3,249,193,113,255);
        }
        save(canvas);
    }

    fun void frame(MidiSequence sequence) {
        sequence.notes(0) => int length;
        if (length<1) return;
        Math.min(length,128) $ int => length;
        int notes[length*5];
        int row[5];
        1 => int endTick;
        for (0 => int i; i<length; i++) {
            if (!sequence.noteData(0,i,row)) return;
            for (0 => int k; k<5; k++) row[k]=>notes[i*5+k];
            Math.max(endTick,row[0]+row[1])$int=>endTick;
        }
        RasterImage canvas;
        canvas.create(320,180);
        canvas.fill(11,21,40,255);
        for (0=>int x;x<320;38 +=> x) canvas.line(x,8,x,172,40,58,77,255);
        for (0=>int y;y<180;12 +=> y) canvas.line(8,y,312,y,37,48,69,255);
        for (0 => int i; i<length; i++) {
            10+notes[5*i]*300/endTick => int x;
            Math.max(10,Math.min(162,122-(notes[5*i+3]-60)*4))$int => int y;
            Math.max(3,notes[5*i+1]*300/endTick)$int => int lengthPx;
            canvas.fillRect(x,y,lengthPx,7,93+notes[5*i+4],225,168,255);
        }
        save(canvas);
    }

    fun void frame(MediaTimelineSession session) {
        if (session.tracks.size()) {
            1=>int finish;
            for (auto track : session.tracks) {
                if (track.selected()==null) continue;
                for (auto region : track.selected().regions)
                    Math.max(finish,region.start+region.length)$int=>finish;
            }
            Math.max(timelineExtent,finish)$int=>timelineExtent;
            RasterImage canvas;
            canvas.create(320,180);
            canvas.fill(11,21,40,255);
            Math.min(session.tracks.size(),8)$int=>int visible;
            Math.min(60,156/visible)$int=>int height;
            for (0=>int t; t<visible; t++) {
                session.tracks[t].selected() @=> MediaTimelinePlaylist playlist;
                14+height*t=>int top;
                top+height/2=>int center;
                canvas.fillRect(5,top,310,height-3,24,43,65,255);
                canvas.line(5,center,315,center,60,74,96,255);
                if (playlist==null) continue;
                for (auto region : playlist.regions) {
                    if (session.tracks[t].midi && region.source>=0 && region.source<session.sequences.size()) {
                        session.sequences[region.source] @=> MidiSequence notes;
                        int data[5];
                        for (0=>int i;i<Math.min(notes.notes(0),64);i++) {
                            if (!notes.noteData(0,i,data)) continue;
                            data[0]-region.offset=>int tick;
                            if (tick<0 || tick>=region.length) continue;
                            5+310*(tick+region.start)/timelineExtent=>int x;
                            Math.max(2,Math.min(region.length-tick,data[1])*310/timelineExtent)$int=>int length;
                            canvas.fillRect(x,center-5+(data[3]%8),length,4,134,239,172,255);
                        }
                    } else if (region.source>=0 && region.source<session.audio.size()) {
                        session.audio[region.source] @=> AudioBuffer samples;
                        5+310*region.start/timelineExtent=>int x;
                        Math.max(2,310*region.length/timelineExtent)$int=>int width;
                        canvas.fillRect(x,top+2,width,height-6,50,59,76,255);
                        for (0=>int i;i<width && x+i<320;i++) {
                            samples.sampleAt(region.offset+i*region.length/width,0)=>float sample;
                            canvas.line(x+i,center,x+i,center-((height/2-3)*sample)$int,253,186,116,255);
                        }
                    }
                }
            }
            save(canvas);
        } else if (session.sequences.size()) frame(session.sequences[0]);
        else if (session.audio.size()) frame(session.audio[0]);
    }

    fun void wire(Model3D model, float coordinates[]) {
        model.meshVertices(0) => int vertices;
        if (coordinates.size()!=vertices*3 || vertices<1) return;
        1000000000.0=>float lowX=>float lowY;
        -1000000000.0=>float highX=>float highY;
        float px[vertices];
        float py[vertices];
        for (0=>int i;i<vertices;i++) {
            coordinates[3*i]+0.37*coordinates[3*i+2]=>px[i];
            coordinates[3*i+1]+0.21*coordinates[3*i+2]=>py[i];
            Math.min(lowX,px[i])=>lowX;
            Math.max(highX,px[i])=>highX;
            Math.min(lowY,py[i])=>lowY;
            Math.max(highY,py[i])=>highY;
        }
        // Keep a minimum view span, so movement is visible even on small rigs.
        Math.min(265/Math.max(3,highX-lowX),142/Math.max(2.5,highY-lowY))=>float scale;
        int sx[vertices];
        int sy[vertices];
        for (0=>int i;i<vertices;i++) {
            (135+(px[i]-(lowX+highX)*0.5)*scale)$int=>sx[i];
            (105-(py[i]-(lowY+highY)*0.5)*scale)$int=>sy[i];
        }
        RasterImage canvas;
        canvas.create(320,180);
        canvas.fill(11,21,40,255);
        for (0=>int i;i<Math.min(model.faces(0),1000);i++) {
            model.faceSize(0,i)=>int corners;
            for (0=>int c;c<corners;c++) {
                model.faceIndex(0,i,c)=>int a;
                model.faceIndex(0,i,(c+1)%corners)=>int b;
                if (a>=0 && b>=0 && a<vertices && b<vertices)
                    canvas.line(sx[a],sy[a],sx[b],sy[b],167,179,255,255);
            }
        }
        for (0=>int i;i<Math.min(vertices,128);i++)
            canvas.fillCircle(sx[i],sy[i],2,240,244,255,255);
        save(canvas);
    }

    fun void frame(Model3D model) {
        model.meshVertices(0) => int vertices;
        if (vertices<1 || vertices>4000) return;
        float xyz[vertices*3];
        if (model.exportPosedVertices(0,xyz) || model.exportVertices(0,xyz)) wire(model,xyz);
    }


    fun void skeletal() {
        // A two-joint ribbon with gradual weights at the elbow.
        Model3D rig;
        float vertices[0];
        float weights[0];
        int faces[0];
        for (0=>int i;i<=12;i++) {
            0.26*i=>float x;
            0.22+0.12*Math.sin(pi*i/12.0)=>float halfWidth;
            Math.max(0,Math.min(1,(x-0.8)/1.35))=>float childWeight;
            vertices << x << -halfWidth << 0.0 << x << halfWidth << 0.0;
            weights << (1-childWeight) << childWeight << (1-childWeight) << childWeight;
            if (i<12) {
                i*2=>int first;
                faces << first << (first+1) << (first+2) << (first+1) << (first+3) << (first+2);
            }
        }
        if (!rig.createMesh(vertices,faces) || !rig.setSkin(0,2,weights) || !rig.setBoneParent(0,1,0)) return;
        [0.0,0.55,1.15,1.65,2.4] @=> float times[];
        [-25.0,12.0,73.0,-10.0,-25.0] @=> float bend[];
        float keys[0];
        for (0=>int i;i<times.size();i++) {
            1.48=>float joint;
            bend[i]*pi/180=>float rad;
            keys << 0.0 << 0.0 << 0.0 << 0.0 << 0.0 << (-8.0+4.0*i);
            keys << (joint*(1-Math.cos(rad))) << (-joint*Math.sin(rad)) << 0.0 << 0.0 << 0.0 << bend[i];
        }
        if (rig.addAnimation(0,"ribbon bend",times,keys)!=0) return;
        float xyz[vertices.size()];
        // Each displayed sample is evaluated by the project skinning API.
        for (0=>int i;i<48;i++) {
            if (rig.sampleAnimation(0,2.4*i/47.0,0) && rig.exportPosedVertices(0,xyz)) wire(rig,xyz);
        }
    }

    fun void blendMotion(Model3D model) {
        model.meshVertices(0) => int vertices;
        if (vertices<1 || vertices>4000 || model.animations()<2) { motion(model); return; }
        float xyz[vertices*3];
        for (0=>int i;i<24;i++) {
            if (model.blendAnimations(0,0.5,1,0.5,i/23.0,0) && model.exportPosedVertices(0,xyz))
                wire(model,xyz);
        }
    }

    fun void motion(Model3D model) {
        model.meshVertices(0) => int vertices;
        if (vertices<1 || vertices>4000 || model.animations()<1) return;
        model.animationDuration(0) => float length;
        if (length<=0) return;
        float xyz[vertices*3];
        // Resample the actual clip instead of interpolating screenshots.
        for (0=>int i;i<24;i++) {
            if (model.sampleAnimation(0,length*i/23.0,0) && model.exportPosedVertices(0,xyz))
                wire(model,xyz);
        }
    }
}

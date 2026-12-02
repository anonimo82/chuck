@import "./VideoTimelineSync.ck";
@import "./VideoTimelineRetime.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int color(RasterImage image) {
    int pixels[image.width()*image.height()*4];
    if(!image.exportPixels(pixels)) return -1;
    return pixels[0]<<16 | pixels[1]<<8 | pixels[2];
}

VideoTimeline timeline;
RasterImage red, blue, output;
red.create(4,4);
red.fill(255,0,0,255);
blue.create(4,4);
blue.fill(0,0,255,255);
verify(timeline.create(4,4,24,1,1,1,0) && timeline.still(red,10)==0 &&
       timeline.still(blue,10)==1 && timeline.addTrack()==0 &&
       !VideoTimelineSync.cameras(timeline,0,[0,1],[0,9],[0,4],8) &&
       timeline.tracks[0].regions.size()==0 &&
       VideoTimelineSync.cameras(timeline,0,[0,1],[0,2],[0,4],8) &&
       timeline.render(3,0,output) && color(output)==0xff0000 &&
       timeline.render(4,0,output) && color(output)==0x0000ff &&
       timeline.tracks[0].at(1).offset==2, "atomic synchronized camera selection");

int offset[1];
verify(VideoTimelineSync.timecodeOffset("00:00:59;29","00:01:00;02",2,offset) && offset[0]==1 &&
       !VideoTimelineSync.timecodeOffset("00:01:00;00","00:01:00;02",2,offset) && offset[0]==1 &&
       VideoTimelineSync.timecodeOffset("23:59:59:24","00:00:00:01",1,offset) && offset[0]==2,
       "validated drop-frame labels and midnight wrap");
AudioBuffer reference, camera, silent;
[0.0,0.2,-0.5,0.4,-0.1,0.8,-0.7,0.1,-0.3,0.9,0.0,0.0] @=> float audioReference[];
[0.0,0.0,0.0,0.2,-0.5,0.4,-0.1,0.8,-0.7,0.1,-0.3,0.9,0.0,0.0] @=> float audioCamera[];
float zero[14];
verify(reference.importSamples(48000,1,audioReference) && camera.importSamples(48000,1,audioCamera) &&
       silent.importSamples(48000,1,zero) &&
       VideoTimelineSync.audioLag(reference,camera,0,1,9,3,0.99,offset) && offset[0]==2 &&
       !VideoTimelineSync.audioLag(reference,silent,0,1,9,3,0.99,offset) && offset[0]==2,
       "bounded audio lag and silent-window rejection");

verify(timeline.sequence([red,blue,red,blue])==2 &&
       VideoTimelineRetime.rate(timeline,2,0,4,2,0)==3 &&
       timeline.sources[3].length==2 && color(timeline.sources[3].frames[1])==0xff0000,
       "accelerate using source frame hold");
verify(VideoTimelineRetime.rate(timeline,2,0,4,0.5,0)==4 &&
       timeline.sources[4].length==8 && color(timeline.sources[4].frames[1])==0xff0000 &&
       color(timeline.sources[4].frames[2])==0x0000ff, "slow motion and frame duplication");
verify(VideoTimelineRetime.rate(timeline,2,0,4,-1,0)==5 &&
       color(timeline.sources[5].frames[0])==0x0000ff &&
       color(timeline.sources[5].frames[3])==0xff0000, "reverse frames");
KeyframeCurve mapping;
verify(mapping.add(0,1,"linear") && mapping.add(1.0/24,0,"linear") &&
       VideoTimelineRetime.curve(timeline,2,mapping,2,0)==6 &&
       color(timeline.sources[6].frames[0])==0x0000ff &&
       color(timeline.sources[6].frames[1])==0xff0000 &&
       VideoTimelineRetime.remap(timeline,2,[0.0,4.0],0)<0, "variable mapping validates all positions");
verify(VideoTimelineRetime.freeze(timeline,2,1,90)==7 && timeline.sources[7].length==90 &&
       color(timeline.sources[7].frames[0])==0x0000ff, "freeze retains selected frame and duration");
verify(VideoTimelineRetime.convert(timeline,2,0,4,12,1,0)==8 &&
       timeline.sources[8].length==8 &&
       VideoTimelineRetime.remap(timeline,2,[0.5],1)==9 &&
       color(timeline.sources[9].frames[0])==0x800080 &&
       timeline.sources[2].length==4, "rate conversion and blend without source changes");

AudioBuffer tone, stretched;
float sine[4800];
for(0=>int i;i<sine.size();i++) Math.sin(2*pi*440*i/48000)*0.4=>sine[i];
verify(tone.importSamples(48000,1,sine) && VideoTimelineRetime.stretchAudio(tone,0.75,stretched) &&
       stretched.frames()==6400 && stretched.sampleRate()==48000 && tone.frames()==4800,
       "pitch-preserving audio stretch uses independent copy");
int pitches[1];
verify(stretched.detectPitches(0,6400,0.01,0.65,pitches) && pitches[0]==69,
       "stretched A4 remains A4");

VideoWriter picture, combined;
int rgba[4*4*4];
float packet[2000];
for(0=>int i;i<packet.size();i++) sine[i]=>packet[i];
verify(red.exportPixels(rgba) && combined.openAV("combined.mkv",4,4,24,48000,1) &&
       combined.appendAV(rgba,packet) && combined.finish() &&
       blue.exportPixels(rgba) && picture.open("picture.mkv",4,4,24) &&
       picture.appendFrame(rgba) && picture.finish() &&
       VideoIO.extractAudio("combined.mkv","audio.wav",0) &&
       VideoIO.muxAudio("picture.mkv","combined.mkv","replaced-picture.mkv") &&
       VideoIO.muxAudio("combined.mkv","audio.wav","rejoined.mkv") &&
       !VideoIO.muxAudio("picture.mkv","combined.mkv","replaced-picture.mkv"),
       "extract rejoin and replace picture or soundtrack by stream selection");

@import "./VideoTimeline.ck";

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
verify(timeline.create(8,4,30000,1001,2,1,1) && timeline.imageAspect()==4 &&
       timeline.frameAt(timeline.timeAt(101))==101 && !timeline.create(0,4,30,1,1,1,0) &&
       timeline.scan==1, "profile dimensions pixel and display ratios rational frames and scan mode");
RasterImage red, blue, result;
verify(red.create(8,4) && red.fill(255,0,0,255) && blue.create(8,4) &&
       blue.fill(0,0,255,255) && timeline.still(red,12)==0 &&
       timeline.sequence([red,blue])==1 && timeline.folder("Images",-1)==0 &&
       timeline.folder("Sequence",0)==1 && timeline.setFolder(1,1),
       "image sequence and hierarchical resource index");

verify(timeline.addTrack()==0 && timeline.addTrack()==1 &&
       timeline.place(0,0,0,0,12)==0 && timeline.place(1,1,1,2,1)==0 &&
       timeline.place(1,1,1,2,2)==-1 && timeline.durationFrames()==12 &&
       timeline.render(1,0,result) && color(result)==0xff0000 &&
       timeline.render(2,0,result) && color(result)==0x0000ff,
       "track composition and nondestructive source interval");
verify(timeline.showTrack(1,0) && timeline.render(2,0,result) && color(result)==0xff0000 &&
       timeline.showTrack(1,1) && timeline.moveTrack(1,0) && timeline.render(2,0,result) &&
       color(result)==0xff0000 && timeline.moveTrack(0,1), "visibility and stable draw order");
verify(timeline.makeProxy(1,4,2,1) && timeline.sources[1].proxies[0].width()==4 &&
       timeline.sources[1].frames[0].width()==8 && timeline.render(2,1,result) &&
       color(result)==0x0000ff, "proxy generation and substitution preserve originals");
verify(timeline.compound(1,2)==2 && timeline.place(1,2,1,6,1)==1 &&
       timeline.render(6,0,result) && color(result)==0x0000ff,
       "rendered compound remains reusable on a track");
VideoTimeline clone;
timeline.duplicate() @=> clone;
verify(clone!=null && clone.showTrack(1,0) && clone.render(6,0,result) &&
       color(result)==0xff0000 && timeline.render(6,0,result) && color(result)==0x0000ff &&
       clone.create(8,4,24,1,1,1,0) && clone.sources.size()==0,
       "independent project duplicate and reset");

VectorImage vector;
verify(vector.create(8,4) && vector.addRect(0,0,8,4,0x00ff00,1)>=0 &&
       timeline.generated(vector,4)==3 && timeline.place(1,3,0,7,4)==2 &&
       timeline.render(7,0,result) && color(result)==0x00ff00 &&
       timeline.makeProxy(3,4,2,1) && timeline.render(7,1,result) && color(result)==0x00ff00,
       "programmable vector source sampled on the source frame grid");

VideoWriter writer;
int pixels[8*4*4];
verify(red.exportPixels(pixels) && writer.open("source.mkv",8,4,24) &&
       writer.appendFrame(pixels) && writer.appendFrame(pixels) && writer.finish() &&
       timeline.video("source.mkv",0,2)==4, "decode video frames into reusable sequence");
VideoClip source;
verify(source.load("source.mkv") && source.scanMode()==0 && source.profile().x==24 &&
       source.profile().z==1 && source.fileTag("encoder")!="" && source.fileTag("missing")=="",
       "video source frame profile and container metadata");

AudioBuffer audio, mixed;
verify(audio.importSamples(48000,1,[0.25,0.5]) && timeline.sound.addAudio(audio)==0 &&
       timeline.addAudioTrack(1)==0 && timeline.addAudioTrack(1)==1 &&
       timeline.sound.addRegion(0,0,0,0,2)>=0 && timeline.sound.addRegion(1,0,0,0,2)>=0 &&
       timeline.mixAudio([0,1],mixed) && mixed.valueAt(1,0)==1.0,
       "audio tracks reuse session assets and offline mix");
verify(timeline.audioState(1,0,1) && timeline.moveAudioTrack(1,0) &&
       timeline.mixAudio([0,1],mixed) && mixed.valueAt(1,0)==0.5 &&
       timeline.audioState(0,1,0) && timeline.mixAudio([0,1],mixed) && mixed.valueAt(0,0)==0.25,
       "audio track order mute and solo");

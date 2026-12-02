@import "./VideoTimelineExport.ck";
@import "../audio/AudioWaveSpatial.ck";
@import "../audio/AudioWaveEffects.ck";
@import "../audio/AudioWaveEqualizer.ck";
@import "SubtitleIO";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

AudioBuffer raw, out, isolated;
verify(raw.importSamples(8000,2,[0.25,0.5,-0.5,0.75]) &&
       AudioWaveChannels.separate(raw,1,isolated) && isolated.sampleAt(1,0)==0.75 &&
       AudioWaveSpatial.route(raw,[1,0,1],out) && out.channels()==3 &&
       out.sampleAt(0,0)==0.5 && out.sampleAt(0,1)==0.25 && out.sampleAt(1,2)==0.75 &&
       isolated.convertChannels(2) && isolated.channels()==2 && isolated.sampleAt(1,1)==0.75 &&
       AudioWaveChannels.separate(raw,1,isolated),
       "extract remap duplicate and convert channels");
verify(AudioWaveSpatial.stereo(isolated,-1.0,1.0,out) &&
       out.sampleAt(0,0)==0.5 && out.sampleAt(0,1)==0 &&
       AudioWaveSpatial.stereo(raw,0.0,0.0,out) &&
       out.sampleAt(0,0)==0.375 && out.sampleAt(0,1)==0.375 &&
       raw.balance(0.5)==0.5,"mono pan stereo width and balance");
verify(isolated.importSamples(8000,1,[1.0,0.0]) &&
       AudioWaveSpatial.binaural(isolated,[0.5,0.0],[0.0,0.25],out) &&
       out.frames()==3 && out.sampleAt(0,0)==0.5 && out.sampleAt(0,1)==0 &&
       out.sampleAt(1,1)==0.25,"binaural impulse and tail");
float samples[512];
1.0=>samples[0];
verify(raw.importSamples(8000,1,samples) &&
       AudioWaveEffects.delay(raw,[2],[0.5],0.5,1.0,8) &&
       raw.sampleAt(2,0)>0 && raw.frames()==520 &&
       AudioWaveEffects.reverb(raw,0,0.5,0.3,1.0,64) &&
       AudioWaveEffects.modulate(raw,0,2,0.1,0.9,0.5),"delay echo reverb modulation");
verify(AudioWaveEqualizer.graphic(raw,32,[250.0,1000.0],[0.0,-6.0]) &&
       AudioWaveEqualizer.filter(raw,32,0,0,2,500.0,1000.0,0.0),"equalization and frequency filtering");

VideoTimeline timeline, independent;
RasterImage red, blue, output;
red.create(16,16);
red.fill(255,0,0,128);
blue.create(16,16);
blue.fill(0,0,255,255);
verify(timeline.create(16,16,4,1,1,1,0) && timeline.addTrack()==0 &&
       timeline.still(red,4)==0 && timeline.still(blue,4)==1 &&
       timeline.place(0,0,0,0,4)==0 && timeline.place(0,1,0,4,4)==1 &&
       independent.create(16,16,4,1,1,1,0) && independent.addTrack()==0 &&
       independent.still(blue,4)==0 && independent.place(0,0,0,0,4)==0,
       "independent sequences");
verify(VideoTimelineExport.movie(timeline,0,timeline.durationFrames(),null,"complete.mkv") &&
       VideoTimelineExport.movie(timeline,2,2,null,"part1.mkv") &&
       VideoTimelineExport.movie(timeline,4,4,null,"part2.mkv") &&
       VideoTimelineExport.movie(independent,0,4,null,"independent.mkv") &&
       !VideoTimelineExport.movie(timeline,0,1,null,"complete.mkv"),
       "complete partial and multiple exclusive movies");
verify(VideoTimelineExport.images(timeline,0,2,"frame-",17,4,".png",0)==2 &&
       output.load("frame-0017.png") && output.pixelAt(0,0,3)==128 &&
       VideoTimelineExport.images(timeline,0,1,"frame-",17,4,".png",0)==0,
       "PNG alpha custom numbering and exclusive writes");
verify(VideoTimelineExport.images(timeline,0,1,"flat-",1,2,".jpg",0x0000ff)==1 &&
       output.load("flat-01.jpg") && output.pixelAt(0,0,3)==255 &&
       output.pixelAt(0,0,0)>110 && output.pixelAt(0,0,2)>110,"JPEG background flattening");
float pcm[16000];
for(0=>int i;i<pcm.size();i++) (i<8000?0.25:0.5)=>pcm[i];
VideoAudio sound;
float firstSample[1];
verify(raw.importSamples(8000,1,pcm) && raw.save("separate.wav") &&
       VideoTimelineExport.movie(timeline,4,4,raw,"combined.mkv") &&
       sound.load("combined.mkv",0) && sound.frames()==8000 && sound.readSamples(0,firstSample) &&
       Math.fabs(firstSample[0]-0.5)<0.0001,"separate audio and combined range");
SubtitleTrack subtitles;
verify(subtitles.add(0,500,"Text") && subtitles.save("sidecar.vtt") &&
       SubtitleIO.text("sidecar.vtt",0)=="Text","subtitle sidecar");
verify(VideoIO.transcodeControlled("complete.mkv","quality.mp4",8,8,"h264",22,0,2,0) &&
       VideoIO.width("quality.mp4")==8 &&
       VideoIO.transcodeControlled("complete.mkv","bitrate.webm",16,16,"vp9",0,160,2,0),
       "resolution CRF bitrate and CPU threads");
verify(VideoIO.transcodeControlled("complete.mkv","two-pass.webm",16,16,"vp9",0,160,2,1) &&
       VideoIO.width("two-pass.webm")==16 &&
       !VideoIO.transcodeControlled("complete.mkv","two-pass.webm",16,16,"vp9",0,160,2,1),
       "two-pass VP9 and exclusive destination");

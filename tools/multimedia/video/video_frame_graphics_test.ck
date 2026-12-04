@import "./VideoCaptionCue.ck";
@import "./VideoTimelineSync.ck";
@import "../audio/AudioWaveDynamics.ck";
@import "SubtitleIO";
@import "VideoIO";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

RasterImage source, processed, result;
source.create(8,8);
source.fill(20,40,60,255);
processed.create(8,8);
processed.fill(220,0,0,128);
float mask[64];
0.5=>mask[1];
1.0=>mask[2];
verify(VideoFrameGraphics.maskedEffect(source,processed,mask,result) &&
       result.pixelAt(0,0,0)==20 && result.pixelAt(1,0,0)==87 &&
       result.pixelAt(2,0,0)==220 && result.pixelAt(2,0,3)==128,"masked frame effect");
verify(VideoFrameGraphics.colorBars(result,8,2) && result.pixelAt(1,0,0)==255 &&
       result.pixelAt(1,0,2)==0 && result.pixelAt(6,1,2)==255 &&
       result.pixelAt(7,1,0)==0 && result.pixelAt(7,1,3)==255,"color bars");

VectorImage red, blue;
red.create(4,4);
red.addRect(0,0,4,4,0xff0000,1.0);
blue.create(4,4);
blue.addRect(0,0,4,4,0x0000ff,1.0);
VideoCaptionCue first, later;
verify(first.configure(100,300,red,1,1,4,4) && later.configure(200,400,blue,2,2,4,4),
       "positioned caption intervals");
[first,later] @=> VideoCaptionCue cues[];
verify(VideoCaptionCue.render(cues,100,source,result) && result.pixelAt(1,1,0)==255 &&
       result.pixelAt(0,0,0)==20,"caption start and position");
verify(VideoCaptionCue.render(cues,200,source,result) && result.pixelAt(1,1,0)==255 &&
       result.pixelAt(2,2,2)==255,"overlapping caption order");
verify(VideoCaptionCue.render(cues,300,source,result) && result.pixelAt(1,1,0)==20 &&
       result.pixelAt(2,2,2)==255,"half-open caption end");
verify(VideoTimelineSync.timecodeLabel(1799,2)=="00:00:59;29" &&
       VideoTimelineSync.timecodeLabel(1800,2)=="00:01:00;02" &&
       VideoTimelineSync.timecodeLabel(17982,2)=="00:10:00;00" &&
       VideoTimelineSync.timecodeLabel(2589408,2)=="00:00:00;00" &&
       VideoTimelineSync.timecodeLabel(25,1)=="00:00:01:00","timecode labels and wrap");

verify(VideoFrameGraphics.noise(result,8,8,42) &&
       VideoFrameGraphics.noise(processed,8,8,42) &&
       result.pixelAt(3,3,0)==processed.pixelAt(3,3,0) &&
       result.pixelAt(3,3,3)==255,"seeded video noise");
verify(VideoFrameGraphics.counter(50,25,10,0)=="12" &&
       VideoFrameGraphics.counter(50,25,10,1)=="8" &&
       VideoFrameGraphics.counter(500,25,10,1)=="0" &&
       VideoFrameGraphics.counter(1,1,Math.INT_MAX,0)=="","counter and countdown");

VectorImage title;
verify(title.create(64,32) && title.addRect(0,0,64,32,0x114422,1.0) &&
       title.addText("Title","Sans",16.0,700,1,6.0,20.0,0x000000,1.0) &&
       title.addText("Title","Sans",16.0,700,1,5.0,19.0,0xffffff,1.0) &&
       title.setShapeStroke(0,0xff0000,1.0,2.0),"styled title and offset shadow");
verify(title.setGradient(0,0,0,[0.0,0.0,1.0,0.0],
                         [0.0,0.0,1.0,1.0,16777215.0,1.0]),"graphic background gradient");
verify(title.setMotionPath([1],"M 0 0 L 10 0","title.curve",0,16) &&
       result.create(64,32) && result.fill(0,0,0,255) &&
       VideoFrameGraphics.vectorOverlay(result,title,1.0,0,0,64,32,0.5),
       "timed graphics and overlay fade");

verify(SubtitleIO.count("source.srt")==1 &&
       SubtitleIO.convert("source.srt","copy.vtt") &&
       SubtitleIO.convert("copy.vtt","copy.ass") &&
       SubtitleIO.text("copy.ass",0)=="Hello\nWorld","SRT VTT ASS round trip");
verify(!SubtitleIO.convert("precision.srt","loss.ass") &&
       SubtitleIO.convertWithLoss("precision.srt","loss.ass")==2 &&
       SubtitleIO.startTime("loss.ass",0)==0.1,"ASS precision loss reported");
verify(!SubtitleIO.convert("styled.ass","plain.srt") &&
       SubtitleIO.convertWithLoss("styled.ass","plain.srt")==2 &&
       SubtitleIO.text("plain.srt",0)=="Styled","ASS style loss reported");
SubtitleTrack track;
VideoCaptionCue caption;
verify(track.load("copy.ass") && track.offset(0.25)==0.25 &&
       caption.fromTrack(track,0,"Sans",12.0,700,0,0xffffff,12.0,1,2,64,32) &&
       caption.startMs==350 && caption.endMs==1150 &&
       caption.graphic.getText(0)=="Hello\nWorld","render cue from imported timing and text");
verify(VideoIO.extractTextSubtitles("embedded.mkv",0,"embedded.vtt") &&
       SubtitleIO.text("embedded.vtt",0)=="Hello\nWorld" &&
       Math.fabs(SubtitleIO.startTime("embedded.vtt",0)-0.1)<0.00001 &&
       !VideoIO.extractTextSubtitles("embedded.mkv",1,"missing.vtt") &&
       !VideoIO.extractTextSubtitles("embedded.mkv",0,"embedded.vtt"),"embedded plain text and exclusive output");

AudioBuffer audio;
verify(audio.importSamples(8000,1,[1.0,0.5,0.25]) &&
       audio.normalize(0.5) && audio.fade(0,3,0.0,1.0) &&
       audio.sampleAt(0,0)==0 && audio.sampleAt(2,0)==0.125 &&
       audio.gain(0.5)==0.5,"audio gain normalization and fade");
verify(audio.importSamples(8000,1,[1.0,0.5,0.25]) &&
       AudioWaveDynamics.compress(audio,-12.0411998266,2.0,0.0,0.0,0.0,0.0) &&
       Math.fabs(audio.sampleAt(0,0)-0.5)<0.00001 &&
       AudioWaveDynamics.limit(audio,-12.0411998266,0.02) && audio.peak()<=0.250001 &&
       AudioWaveDynamics.gate(audio,-6.1,20.0,0.0,0.0) && audio.peak()<=0.025001,
       "compressor limiter and gate");

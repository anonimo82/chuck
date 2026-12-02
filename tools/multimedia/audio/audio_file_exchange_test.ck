@import "./AudioWaveFileExport.ck";
@import "VideoIO";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

AudioBuffer audio, loaded;
float signal[4800];
for(0=>int i;i<signal.size();i++) Math.sin(i*2*pi/100)*0.4=>signal[i];
verify(audio.importSamples(48000,1,signal) && audio.saveTaggedWav("source.wav",
       "Title","Artist","Album","2026","Genre","Comment",[17,200]) &&
       !audio.saveTaggedWav("source.wav","New","","","","","",[100]),
       "exclusive WAV with metadata");
verify(AudioIO.fileTag("source.wav",0)=="Title" &&
       AudioIO.fileTag("source.wav",1)=="Artist" &&
       AudioIO.fileTag("source.wav",2)=="Album" &&
       AudioIO.fileTag("source.wav",3)=="2026" &&
       AudioIO.fileTag("source.wav",4)=="Genre" &&
       AudioIO.fileTag("source.wav",5)=="Comment","read six WAV tags");
int query[0], frames[2];
verify(AudioIO.readCueFrames("source.wav",query)==2 &&
       AudioIO.readCueFrames("source.wav",frames)==2 && frames[0]==17 && frames[1]==200 &&
       !audio.saveTaggedWav("invalid.wav","","","","","","",[17,17]),"WAV cue frames");
for(auto ext : [".aiff",".au",".flac",".mp3",".ogg",".opus"]) {
    verify(audio.save("audio"+ext) && loaded.load("audio"+ext) && loaded.frames()>0,
           "audio round trip "+ext);
}
VideoAudio decoded;
for(auto ext : [".aac",".m4a",".wma"]) {
    "encoded"+ext=>string destination;
    verify(VideoIO.transcodeAudioFile("source.wav",destination,0,96) &&
           decoded.load(destination,0) && decoded.frames()>0 && decoded.channels()==1 &&
           !VideoIO.transcodeAudioFile("source.wav",destination,0,96),"standalone codec "+ext);
}
verify(VideoIO.convertAudio("encoded.aac","decoded.wav",0) && loaded.load("decoded.wav"),
       "decode standalone AAC to WAV");
AudioWaveFileExport exporter;
16=>exporter.bits;
1=>exporter.ditherSeed;
verify(exporter.writeBatch(audio,[0,100],[100,200],["range1.wav","range2.wav"])==2 &&
       loaded.load("range2.wav") && loaded.frames()==200 &&
       exporter.writeBatch(audio,[0,100],[100,200],["new.wav","range2.wav"])==1,
       "range export batch keeps completed outputs");

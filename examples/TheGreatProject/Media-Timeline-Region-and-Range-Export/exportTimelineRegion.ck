// ARD-73.02: export Timeline Region.
// Arguments: new.wav.
@import "../../../tools/multimedia/midi/MediaTimelineExchange.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

AudioBuffer audio;
float pcm[8000];
for(0 => int frame; frame < pcm.size(); frame++)
    Math.sin(frame*2*pi/100)*0.25 => pcm[frame];
check(audio.importSamples(8000,1,pcm), "create mono PCM");
MediaTimelineSession timeline;
check(timeline.create(8000,1,480,120.0) && timeline.addTrack(1,0)==0 &&
      timeline.addAudio(audio)==0 && timeline.addRegion(0,0,100,800,400)==0, "place an audio region");
timeline.tracks[0].selected().at(0) @=> MediaTimelineRegion region;
0.5 => region.gain;
AudioWaveFileExport setting;
24 => setting.bits;
AudioBuffer decoded;
check(MediaTimelineExchange.exportRegion(timeline,0,0,me.arg(0),setting) && decoded.load(me.arg(0)), "export region with gain");
<<< "region frames", decoded.frames(), "output peak", decoded.peak() >>>;

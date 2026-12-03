// AUD-28.02: import Wave Frequency Response.
// The response table stores frequency in Hz, gain in dB, and interpolation.
@import "../../../tools/multimedia/audio/AudioWaveEqualizer.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.5),"generate a test tone");
audio.sampleAt(1025,0) => float dry;
check(AudioWaveEqualizer.importResponse(audio,256,me.dir()+"../data/wave-response.tsv"),"load and apply the response");
check(Math.fabs(audio.sampleAt(1025,0)) < Math.fabs(dry)*0.4,"attenuate the 512 Hz tone");
<<< "sample before filtering",dry >>>;
<<< "sample near the center after filtering",audio.sampleAt(1025,0) >>>;

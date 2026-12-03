// AUD-28.01: apply Arbitrary Wave Response.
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
float response[129];
for(0=>int i;i<response.size();i++) (i<32?0.25:1.0)=>response[i];
check(audio.applyFrequencyResponse(response),"process the source buffer");
<<< "sample near the center after filtering",audio.sampleAt(1025,0) >>>;

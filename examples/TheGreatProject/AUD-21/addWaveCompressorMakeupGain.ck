// AUD-21.06: add Wave Compressor Makeup Gain.
@import "../../../tools/multimedia/audio/AudioWaveDynamics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.5,0.25,0.125]),"prepare PCM");
check(AudioWaveDynamics.compress(audio,-12.0,2.0,0.0,0.0,0.0,3.0),"process the source buffer");
for(0=>int i;i<audio.frames();i++) <<< "compressed sample",i,audio.sampleAt(i,0) >>>;

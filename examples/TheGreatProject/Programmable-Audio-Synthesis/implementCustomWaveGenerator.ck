// AUD-17.04: implement Custom Wave Generator.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

class Ramp extends AudioWaveGenerator {
    fun float sample(int frame, int rate) { return frame $ float / rate; }
}
Ramp generator;
AudioBuffer audio;
check(generator.render(audio,8,8000),"render a caller-defined ramp");
<<< "first and last sample",audio.sampleAt(0,0),audio.sampleAt(7,0) >>>;

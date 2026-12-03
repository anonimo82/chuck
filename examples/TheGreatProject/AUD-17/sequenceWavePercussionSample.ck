// AUD-17.03: sequence Wave Percussion Sample.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer hit, rhythm;
check(AudioWaveGenerator.percussion(hit,256,8000,1,150,42),"generate a percussion sample");
check(AudioWaveGenerator.rhythm(rhythm,hit,8000,512,[0,1,0,1]),"place the hit at two steps");
<<< "rest sample and copied hit sample",rhythm.sampleAt(10,0),rhythm.sampleAt(522,0) >>>;

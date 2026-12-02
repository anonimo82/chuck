// AUD-45.03: render wave vocoder.
@import "../../../tools/multimedia/audio/AudioWaveVocoder.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer modulator,carrier,result;
check(AudioWaveGenerator.tone(modulator,2048,8000,0,400,0.5) &&
      AudioWaveGenerator.tone(carrier,2048,8000,0,480,0.5),"create modulator and carrier tones");
check(AudioWaveVocoder.render(modulator,carrier,result,8,100,3200,0.03) &&
      result.peak()>0.01,"apply the modulator envelope in eight bands");
<<< "vocoded frames and peak",result.frames(),result.peak() >>>;

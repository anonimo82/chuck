// AUD-53.01: edit wave time frequency rectangle.
@import "../../../tools/multimedia/audio/AudioWaveSpectral.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.5),"generate a test tone");
// The rectangle covers frames [0, 1024) and frequencies from 256 to 768 Hz.
check(AudioWaveSpectral.edit(audio,256,1,4,[0.0,1024.0,256.0,768.0,0.5]),"set the gain inside the rectangle");
check(Math.fabs(audio.sampleAt(516,0)-0.25)<0.015 &&
      Math.fabs(audio.sampleAt(1540,0)-0.5)<0.00001,"apply the gain only to the selected time span");
<<< "sample inside and outside the rectangle",audio.sampleAt(516,0),audio.sampleAt(1540,0) >>>;

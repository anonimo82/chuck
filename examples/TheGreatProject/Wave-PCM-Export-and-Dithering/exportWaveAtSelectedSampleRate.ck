// AUD-63.02: export wave at selected sample rate.
// Arguments: unused output WAV path.
@import "../../../tools/multimedia/audio/AudioWaveFileExport.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.5),"generate a test tone");
check(me.args()==1,"supply an unused WAV path");
AudioWaveFileExport writer;
16000=>writer.sampleRate;
check(writer.write(audio,0,audio.frames(),me.arg(0)),"resample and export the WAV");
AudioBuffer reopened;
check(reopened.load(me.arg(0)) && reopened.sampleRate()==16000 && audio.sampleRate()==8192,"check the file and source rates");
<<< "original and exported sample rates",audio.sampleRate(),reopened.sampleRate() >>>;

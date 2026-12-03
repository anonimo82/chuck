// ARD-72.02: resample Media Audio For Export.
// Arguments: new.wav.
@import "../../../tools/multimedia/audio/AudioWaveFileExport.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply the paths listed in the header");
AudioBuffer audio, decoded;
float pcm[1024];
check(audio.importSamples(8000,1,pcm),"create an 8 kHz source");
AudioWaveFileExport setting;
16000=>setting.sampleRate;
16=>setting.bits;
check(setting.write(audio,0,audio.frames(),me.arg(0)) && decoded.load(me.arg(0)),"export and reload at 16 kHz");
<<< "source and exported rates",audio.sampleRate(),decoded.sampleRate() >>>;

// ARD-60.01: measure Momentary Audio Loudness.
@import "../../../tools/multimedia/audio/AudioWaveLevels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
float pcm[384000];
for(0=>int i;i<pcm.size();i++) (i<192000?0.05:0.25)*Math.sin(2*pi*1000*i/48000)=>pcm[i];
check(audio.importSamples(48000,1,pcm),"generate eight seconds with a level change");
AudioWaveLevels.loudnessWindows(audio,4) @=> float windows[];
<<< "400 ms first and last LUFS",windows[0],windows[windows.size()-1] >>>;

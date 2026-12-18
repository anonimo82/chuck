// AUD-03.03: measure Wave Clip Duration.
@import "../../../tools/multimedia/audio/AudioWaveProject.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioWaveProject project;
check(project.create(8000),"create an 8 kHz project");
AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
project.addTrack(1,4) @=> AudioWaveTrack track;
check(track!=null && track.add(audio,10,"Excerpt")==0,"place a named clip at frame ten");
<<< "clip frames and seconds",track.at(0).audio.frames(),track.at(0).audio.frames()/8000.0 >>>;

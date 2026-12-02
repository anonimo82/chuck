// AUD-06.03: select Wave Track Group.
@import "../../../tools/multimedia/audio/AudioWaveProject.ck";
@import "../../../tools/multimedia/audio/AudioWaveSamples.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioWaveProject project;
check(project.create(8000),"create an 8 kHz project");
project.addTrack(1,4) @=> AudioWaveTrack mono;
project.addTrack(2,4) @=> AudioWaveTrack stereo;
check(mono!=null && stereo!=null,"create two tracks");
<<< "tracks identified in group",project.selectGroup(4).size() >>>;

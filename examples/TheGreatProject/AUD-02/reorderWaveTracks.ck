// AUD-02.04: reorder Wave Tracks.
@import "../../../tools/multimedia/audio/AudioWaveProject.ck";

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
check(project.reorder(1,0),"move stereo track to the front");
<<< "first track is stereo",project.tracks[0]==stereo >>>;

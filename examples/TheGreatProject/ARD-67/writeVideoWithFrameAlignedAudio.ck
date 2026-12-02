// ARD-67.01: write Video With Frame Aligned Audio.
// Arguments: new.mkv.
@import "../../../tools/multimedia/midi/MediaTimelineVideo.ck";
@import "../../../tools/multimedia/audio/AudioWaveAudit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply the paths listed in the header");

VideoWriter writer;
check(writer.openAV(me.arg(0),2,2,3,8000,1),"open FFV1/PCM writer");
int rgba[16];
for(0=>int i;i<4;i++) 255=>rgba[4*i+3];
for(0=>int frame;frame<3;frame++){
    float pcm[writer.nextAudioFrames()];
    check(writer.appendAV(rgba,pcm),"append exactly the next frame's PCM block");
    <<< "samples for frame",frame,pcm.size() >>>;
}
check(writer.finish(),"finish AV export");

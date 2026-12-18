// KDN-23.01: align Cameras By Audio.
@import "../../../tools/multimedia/video/VideoTimelineSync.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer reference, camera;
int lag[1];
check(reference.importSamples(48000,1,[0.0,0.2,-0.5,0.4,-0.1,0.8,-0.7,0.1,-0.3,0.9,0.0,0.0]) &&
      camera.importSamples(48000,1,[0.0,0.0,0.0,0.2,-0.5,0.4,-0.1,0.8,-0.7,0.1,-0.3,0.9,0.0,0.0]),
      "construct matching signals with an offset");
check(VideoTimelineSync.audioLag(reference,camera,0,1,9,3,0.99,lag),"find audio lag");
<<< "lag in samples",lag[0] >>>;

// ARD-29.03: position Mixer Track In Stereo.
@import "../../../tools/multimedia/midi/MediaTimelineMixer.ck";
@import "../../../tools/multimedia/midi/MediaMixerGroup.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimelineMixer mixer;
check(mixer.add(0)==0 && mixer.add(0)==1 && mixer.add(1)==2 && mixer.add(2)==3 &&
      mixer.add(3)==4 && mixer.add(4)==5,"configure tracks and buses");
Step left, right;
0.25=>left.next;
0.125=>right.next;
left=>mixer.at(0).input[0];
right=>mixer.at(1).input[0];
mixer.at(2).post[0]=>blackhole;
mixer.at(3).post[0]=>blackhole;
mixer.at(4).post[0]=>blackhole;
mixer.at(5).post[0]=>blackhole;
mixer.at(0).post[0]=>blackhole;
mixer.at(0).post[1]=>blackhole;
check(mixer.at(0).spatial(1,0.5,1.0),"configure stereo fader output");
mixer.refresh();
1::samp=>now;
<<< "left and right",mixer.at(0).post[0].last(),mixer.at(0).post[1].last() >>>;

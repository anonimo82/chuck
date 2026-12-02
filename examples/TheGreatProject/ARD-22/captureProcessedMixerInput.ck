// ARD-22.02: capture Processed Mixer Input.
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
0.5=>mixer.at(0).gain;
mixer.refresh();
mixer.at(0).post[0]=>blackhole;
Gain effect;
2.0=>effect.gain;
check(mixer.at(0).insert(0,effect),"double signal before fader");
1=>mixer.at(0).armed;
AudioBuffer captured;
check(mixer.capture(0,0,1,2,captured),"record selected tap");
<<< "captured first sample",captured.sampleAt(0,0) >>>;

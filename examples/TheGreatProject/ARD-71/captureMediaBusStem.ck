// ARD-71.03: capture Media Bus Stem.
@import "../../../tools/multimedia/midi/MediaTimelineStems.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimelineMixer mixer;
check(mixer.add(0)==0 && mixer.add(2)==1 && mixer.add(3)==2 &&
      mixer.connect(0,0,1,0,1,1.0)>=0 && mixer.connect(1,0,2,0,1,0.5)>=0,
      "route one track through a subgroup to master");
Step signal=>mixer.at(0).input[0];
0.5=>signal.next;
mixer.refresh();
MediaTimelineStems stems;
check(stems.capture(mixer,[0,1,2],[1,1,2],now+2::samp,8),"capture all three stems simultaneously");
<<< "bus channels and first sample",stems.stems[2].channels(),stems.stems[2].sampleAt(0,0) >>>;

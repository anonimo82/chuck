@import "./MediaMixerGroup.ck";
@import "./MediaMixerListen.ck";
@import "./MediaMidiPatch.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

class SoftwarePort extends MediaMidiEndpoint {
    int total;
    int pitch;
    fun int receive(MidiMsg message) {
        total++;
        message.data2=>pitch;
        return 1;
    }
}

MediaTimelineMixer mixer;
check(mixer.add(0)==0 && mixer.add(0)==1 && mixer.add(1)==2 && mixer.add(2)==3 &&
      mixer.add(3)==4 && mixer.add(4)==5,"mixer roles");
Step source,inputB;
0.25=>source.next; 0.125=>inputB.next;
source=>mixer.at(0).input[0];
inputB=>mixer.at(1).input[0];
Gain effect;
2.0=>effect.gain;
check(mixer.at(0).insert(0,effect),"insert a processor between input and pre-fader");
mixer.at(0).post[0]=>blackhole;
0.5=>mixer.at(0).gain;
mixer.refresh();
AudioBuffer raw,processed;
1=>mixer.at(0).armed;
check(mixer.capture(0,0,0,2,raw) && mixer.capture(0,0,1,2,processed) &&
      raw.sampleAt(0,0)==0.25 && processed.sampleAt(0,0)==0.5 &&
      !mixer.capture(1,0,0,1,raw),"pre and post processing capture");

mixer.at(4).post[0]=>blackhole;
mixer.at(5).post[0]=>blackhole;
check(mixer.connect(0,0,2,0,0,1.0)==0 && mixer.connect(0,0,3,0,1,1.0)==1 &&
      mixer.connect(1,0,3,0,1,1.0)==2 && mixer.connect(3,0,4,0,1,1.0)==3 &&
      mixer.connect(2,0,5,0,1,1.0)==4 && mixer.connect(4,0,0,0,1,1.0)== -1,
      "fan-out, summing, bus returns and cycle rejection");
samp=>now;
check(mixer.at(4).post[0].last()==0.375 && mixer.at(5).post[0].last()==0.5 &&
      mixer.disconnect(2),"independent master and foldback mixes");
samp=>now;
check(mixer.at(4).post[0].last()==0.25,"disconnect changes graph");

MediaMixerGroup group;
check(group.add(mixer.at(0)) && group.add(mixer.at(1)) && !group.add(mixer.at(0)) &&
      group.configure(0.5,0,1,1) && mixer.at(1).armed && mixer.at(1).solo,
      "collective gain solo and arm");
mixer.refresh();
samp=>now;
check(mixer.at(0).post[0].last()==0.125 && group.configure(1.0,1,0,0),
      "VCA gain multiplies individual fader");
mixer.refresh();
samp=>now;
check(mixer.at(0).post[0].last()==0.0 && group.configure(1.0,0,0,0),
      "group mute");

Gain listen=>blackhole;
MediaMixerListen monitor;
mixer.refresh();
check(monitor.select(mixer,0,0,0,listen),"select isolated PFL");
samp=>now;
check(listen.last()==0.5 && monitor.select(mixer,0,0,1,listen),"listen before and after fader");
samp=>now;
check(listen.last()==0.25,"AFL follows current fader");

mixer.at(0).post[1]=>blackhole;
check(mixer.at(0).spatial(1,1.0,1.0),"mono pan");
mixer.refresh();
samp=>now;
check(Math.fabs(mixer.at(0).post[0].last())<0.00001 && mixer.at(0).post[1].last()==0.25 &&
      mixer.at(0).spatial(0,-0.5,0.0),"pan and stereo balance/width");
mixer.refresh();
samp=>now;
check(mixer.at(0).post[0].last()==0.125 && mixer.at(0).post[1].last()==0.0625,
      "stereo width and balance matrix");

mixer.at(0).automation @=> KeyframeCurve curve;
check(curve.insert(2.0,0.5,"linear") && curve.insert(0.0,0.0,"linear") &&
      curve.insert(1.0,0.5,"linear") && curve.set(1,1.0,1.0,"linear") &&
      curve.remove(2) && curve.moveKey(1,2.0) && curve.keyTime(1)==2.0 &&
      mixer.at(0).automate(1.0) && mixer.at(0).gain==0.5,"automation points and order");

MediaMidiPatch midi;
SoftwarePort a,b;
MidiMsg message;
0x90=>message.data1; 64=>message.data2; 90=>message.data3;
check(midi.connect(7,a)==0 && midi.connect(7,b)==1 && midi.connect(8,b)==2 &&
      midi.dispatch(7,message)==2 && midi.dispatch(8,message)==1 &&
      a.total==1 && b.total==2 && b.pitch==64 && midi.disconnect(1) &&
      midi.dispatch(7,message)==1,"MIDI patch fan-out, merge and disconnect");

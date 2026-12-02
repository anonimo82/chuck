// ARD-76.04: dispatch Local Media Session Osc Edit.
// Arguments: .
@import "../../../tools/multimedia/midi/MediaTimelineControl.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==0,"supply the paths listed in the header");
MediaTimelineSession timeline;
MediaTimelineControl control;
AudioBuffer audio;
check(timeline.create(8000,1,480,120) && audio.importSamples(8000,1,[0.25,0.5,0.75,1.0]) &&
      timeline.addAudio(audio)==0 && control.bind(timeline) &&
      control.apply([[0,1,0],[1,0,0,0,100,4]]),"build track and region through the controller");
OscIn input;
0=>input.port;
input.addAddress("/timeline/region/move, iii");
while(input.port()<1) 1::ms=>now;
check(input.port()>0,"open an ephemeral OSC port");
OscOut sender;
sender.dest("127.0.0.1",input.port());
0=>int applied;
for(0=>int attempt;attempt<2000 && !applied;attempt++) {
    sender.start("/timeline/region/move");
    sender.add(0).add(0).add(300);
    sender.send();
    10::ms=>now;
    control.poll(input,1)=>applied;
}
check(applied==1 && timeline.tracks[0].selected().at(0).start==300,"apply the typed loopback edit");
<<< "updated timeline position",timeline.tracks[0].selected().at(0).start >>>;

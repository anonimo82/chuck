@import "./MusicScoreXml.ck";
@import "./MusicScoreMidi.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int near(float a, float b) { return Math.fabs(a-b)<0.00001; }

MusicScore score;
score.part("P1","Piano",1) @=> ScorePart part;
part.instrument(1,"Piano",0);
2=>part.midiChannel;
part.measure("1") @=> ScoreMeasure first;
part.measure("2") @=> ScoreMeasure next;
ScoreNote lead, rest, tail, replace, trilled;
lead.pitch(0,4,0,"");
tail.pitch(0,4,0,"");
replace.pitch(4,4,0,"");
trilled.pitch(5,4,0,"");
verify(first.add(rest,1,1,@(0,1),@(3,1),1)==0 &&
       first.add(lead,1,1,@(3,1),@(1,1),0)==1 &&
       next.add(tail,1,1,@(0,1),@(1,1),0)==0 &&
       part.link(0,1,0,1,1,0), "construct linked elements");
verify(part.replaceNote(0,0,replace,1,2,@(0,1),@(1,1),0) &&
       !part.replaceNote(0,1,rest,1,1,@(3,1),@(1,1),1) &&
       part.at(0,0)==replace && part.removeNote(0,0) &&
       part.links[0].fromNote==0 && part.at(0,0)==lead, "query edit delete and remap links");
lead.lyric(1,"one & two","single");
lead.expression(0,"f");
trilled.expression(1,"staccato");
trilled.expression(2,"trill-mark");
next.add(trilled,1,1,@(1,1),@(1,1),0);
first.direction(0,0,@(0,1),"",90);
first.direction(5,1,@(1,1),"64",127);
next.direction(5,1,@(2,1),"64",0);
next.direction(2,1,@(1,1),"Am",0);
next.direction(3,1,@(1,1),"dolce",0);
first.key(1,2,"major");

MusicXMLDocument xml;
string losses[0], loadedTitles[0];
["Work & title","Movement"] @=> string titles[];
verify(MusicScoreXml.write(score,xml,2,titles,losses) && xml.name(0)=="score-timewise" &&
       xml.xml().find("Work &amp; title")>=0, "timewise XML in memory and escaped file metadata");
verify(xml.save("exchange.mxl") && !xml.save("exchange.mxl") &&
       xml.convert(1) && xml.name(0)=="score-partwise" && xml.save("exchange.musicxml"),
       "MXL and XML file export with exclusive creation");
MusicXMLDocument zipped;
verify(zipped.load("exchange.mxl") && zipped.name(0)=="score-timewise", "MXL import");
MusicScoreXml.read(zipped,loadedTitles,losses) @=> MusicScore decoded;
verify(decoded!=null && decoded.parts[0].links.size()==1 &&
       decoded.parts[0].at(0,0).lyrics[0]=="one & two" &&
       decoded.parts[0].measures[0].fifths[0]==2 &&
       loadedTitles[0]=="Work & title" && decoded.parts[0].midiChannel==2 &&
       near(decoded.secondsAt(0,0,@(3,1)),2.0), "typed round trip with separate metadata");
verify(zipped.load("exchange.musicxml") && !zipped.parse("<broken/>") &&
       !zipped.parse("<!DOCTYPE score-partwise [<!ENTITY x 'test'>]><score-partwise/>") &&
       zipped.name(0)=="score-partwise", "parse validation preserves document and rejects declarations");

ScoreMidiPolicy policy;
MidiSequence midi;
verify(MusicScoreMidi.toMidi(decoded,midi,480,[0,1],policy,losses) &&
       midi.tracks()==2 && midi.noteLength(1,0)==960 &&
       midi.notes(1)>1, "MIDI notes with tie merging and programmable ornament gate");
MusicScoreMidi.fromMidi(midi,0,1,losses) @=> MusicScore imported;
verify(imported!=null && imported.parts[0].midiChannel==2 &&
       imported.parts[0].programs[0]==0 && imported.parts[0].measures.size()==2 &&
       imported.parts[0].links.size()>0 &&
       imported.parts[0].measures[0].voiceNotes(1,1)[0].rest, "MIDI import creates measures and rests");
verify(imported.parts[0].measures[0].directions.size()>1 &&
       imported.parts[0].measures[0].directions[1].kind==5 &&
       near(imported.secondsAt(0,0,@(3,1)),2.0), "MIDI CC and tempo round trip");
first.repeats(1,0);
next.repeats(0,2);
MusicScoreMidi.itinerary(part) @=> int order[];
verify(order.size()==4 && order[0]==0 && order[1]==1 && order[2]==0 && order[3]==1,
       "repeat itinerary and explicit jumps");

MusicScore navigation;
navigation.part("P1","Voice",1) @=> ScorePart nav;
nav.measure("1").navigation("","sign");
nav.measure("2").jumps("","coda",0,0);
nav.measure("3").jumps("sign","",0,0);
nav.measure("4").navigation("coda","");
MusicScoreMidi.itinerary(nav) @=> order;
verify(order.size()==6 && order[2]==2 && order[3]==0 && order[4]==1 && order[5]==3,
       "dal segno and to coda expansion");
MidiSequence unquantized;
unquantized.create(480,120);
unquantized.addNote(0,43,100,0,60,90);
unquantized.addNote(0,43,100,0,64,90);
unquantized.addNote(0,84,100,0,67,88);
unquantized.addCC(0,12,0,74,1);
MusicScoreMidi.fromMidi(unquantized,20,1,losses) @=> MusicScore quantized;
verify(quantized!=null && unquantized.tickAt(0,2)==43 &&
       quantized.parts[0].measures[0].voiceNotes(1,1)[2].chord &&
       quantized.parts[0].measures[0].voiceNotes(1,2).size()>1 &&
       losses[losses.size()-1]=="Unsupported MIDI controller 74", "quantization chord voice and loss diagnostics");

MusicXMLDocument malformed;
verify(malformed.parse("<score-partwise><part-list><score-part id='P1'><part-name>X</part-name></score-part></part-list><part id='P1'><measure number='1'><note><pitch><step>C</step><alter>oops</alter><octave>4</octave></pitch><duration>1</duration></note></measure></part></score-partwise>") &&
       MusicScoreXml.read(malformed,loadedTitles,losses)==null, "musical validation rejects malformed pitch alteration");
int lyricLoss, textLoss;
for(auto message : losses) {
    if(message=="Lyric syllables omitted in MIDI") 1=>lyricLoss;
    if(message=="Text and harmony markings omitted in MIDI") 1=>textLoss;
}
verify(lyricLoss && textLoss, "MIDI omission diagnostics identify lyrics words and harmony");

// ARD-07.02: verify Consolidated Media Assets.
// Arguments: restored/source.wav:restored/source.mid.
// python tools/multimedia/midi/media_assets.py pack assets.zip source.wav source.mid
// python tools/multimedia/midi/media_assets.py restore assets.zip restored
@import "../../../tools/multimedia/midi/MediaTimelineSession.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2,"supply the paths listed in the header");
AudioBuffer audio;
MidiSequence midi;
MediaTimelineSession session;
check(audio.load(me.arg(0)) && midi.load(me.arg(1)),"read restored WAV and MIDI assets");
check(session.create(audio.sampleRate(),audio.channels(),480,120) &&
      session.addAudio(audio)==0 && session.addMidi(midi)==0,"rebuild a session from consolidated sources");
<<< "audio and MIDI sources",session.audio.size(),session.sequences.size() >>>;

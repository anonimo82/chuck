// ARD-06.03: inspect Media Session Identifier.
// Arguments: report.json.
// From the repository root, using an existing PCM input:
// python tools/multimedia/audio/audio_file.py export input.wav tagged.m4a --tag "identifier=session-001"
// python tools/multimedia/audio/audio_file.py probe tagged.m4a > report.json
// Run the ChucK example on the resulting UTF-8 report.

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply the paths listed in the header");
FileIO report;
check(report.open(me.arg(0),FileIO.READ),"open the metadata report");
report.readLine()=>string json;
report.close();
check(json.find("\"identifier\": \"session-001\"")>=0,"find the exported identifier field");
<<< "verified identifier","session-001" >>>;

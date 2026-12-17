// Reward each new press. Detect the rising edge so a held key counts only once.

[0,1,1,0,1,0,1,0,1] @=> int keyCode[];
0 => int energy;
0 => int before;
for (0 => int i; i < keyCode.size(); i++) {
    if (keyCode[i] && !before) Math.min(100, energy + 30) $ int => energy;
    keyCode[i] => before;
    <<< "energy", energy >>>;
}

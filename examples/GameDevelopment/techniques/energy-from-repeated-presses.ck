// Reward each new press. Detect the rising edge so a held key counts only once.

[0,1,1,0,1,0,1,0,1] @=> int tasto[];
0 => int energia;
0 => int prima;
for (0 => int i; i < tasto.size(); i++) {
    if (tasto[i] && !prima) Math.min(100, energia + 30) $ int => energia;
    tasto[i] => prima;
    <<< "energy", energia >>>;
}

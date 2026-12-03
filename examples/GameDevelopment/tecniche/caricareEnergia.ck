// Premia ogni nuova pressione. Il fronte di salita impedisce a un tasto tenuto premuto di contare più volte.

[0,1,1,0,1,0,1,0,1] @=> int tasto[];
0 => int energia;
0 => int prima;
for (0 => int i; i < tasto.size(); i++) {
    if (tasto[i] && !prima) Math.min(100, energia + 30) $ int => energia;
    tasto[i] => prima;
    <<< "energia", energia >>>;
}

// Entra nello stato scala se il personaggio ? in contatto e preme su. In questo stato usa la velocit? di arrampicata e limita la quota alla sommit?.

[0,1,1,1,1,1,1,1,0] @=> int su[];
0.0 => float y;
3.0 => float cima;
0 => int scala;
for (0 => int i; i < su.size(); i++) {
    // Il personaggio si trova alla base della scala nel frame iniziale.
    if (!scala && y==0 && su[i]) 1 => scala;
    if (scala && su[i]) Math.min(cima, y+0.5) => y;
    if (y==cima) 0 => scala;
    <<< "quota", y, "arrampicata", scala >>>;
}

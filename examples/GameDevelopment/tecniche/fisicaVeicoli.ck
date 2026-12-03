// Integra accelerazione e resistenza a passo fisso. Cambia i coefficienti di trazione, portanza, galleggiamento e resistenza secondo il mezzo.

["terra","aria","superficie","sommerso"] @=> string mezzi[];
[4.0,5.0,2.4,1.8] @=> float spinta[];
[1.2,0.3,0.8,1.5] @=> float attrito[];
[0.0,12.0,10.5,9.5] @=> float sostegno[];
for (0 => int i; i < mezzi.size(); i++) {
    0.0 => float vx;
    0.0 => float vy;
    for (0 => int frame; frame < 10; frame++) {
        (spinta[i]-attrito[i]*vx)*0.1 +=> vx;
        if (i != 0) (sostegno[i]-9.8-attrito[i]*vy)*0.1 +=> vy;
    }
    <<< mezzi[i],vx,vy >>>;
}

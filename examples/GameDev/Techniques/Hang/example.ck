// Grab the ledge when the hands cross it while falling and the character has room. Suspend gravity until the player climbs up or lets go.

2.0 => float edge;
2.3 => float handsBefore;
1.8 => float handsAfter;
handsBefore >= edge && handsAfter <= edge => int hanging;
if (hanging) {
    edge - 0.8 => float feet;
    <<< "hanging",feet >>>;
    <<< "climbed",edge >>>;
}

// Track speed and lateral position separately. Curves push the vehicle toward the edge. Use a/d to steer and w to accelerate.

"wwwawdwawwwww" => string mosse;
if (me.args()) me.arg(0) => mosse;
0.0 => float distanza => float laterale => float velocita;
for (0 => int i; i < mosse.length() && distanza < 18; i++) {
    mosse.charAt(i) => int t;
    Math.max(0,Math.min(3,velocita+(t==119)*0.7-0.1)) => velocita;
    0.4*((t==100)-(t==97)) + 0.12*Math.sin(distanza)*velocita +=> laterale;
    if (Math.fabs(laterale)>1) 0.6 *=> velocita;
    velocita +=> distanza;
    <<< "distance, lane, speed",distanza,laterale,velocita >>>;
}

// Find where the ball's path crosses the target plane. A goal crosses the goal line. A dunk crosses the hoop's horizontal plane from above.

// Measure u and v on the target plane.
fun vec2 incrocio(float t, vec2 prima, vec2 dopo) {
    return prima + t*(dopo-prima);
}

8.5 => float primaX;
11.0 => float dopoX;
10.0 => float porta;
if (primaX < porta && dopoX >= porta) {
    (porta-primaX)/(dopoX-primaX) => float t;
    incrocio(t,@(1.0,1.3),@(2.0,1.8)) => vec2 punto;
    <<< "goal", punto.x > 0 && punto.x < 3 && punto.y > 0 && punto.y < 2, punto >>>;
}

3.4 => float primaY;
2.8 => float dopoY;
3.05 => float ferro;
if (primaY > ferro && dopoY <= ferro) {
    (ferro-primaY)/(dopoY-primaY) => float t;
    incrocio(t,@(0.1,0.12),@(0.05,0.04)) => vec2 punto;
    // Require the dunk state to distinguish a dunk from a shot.
    1 => int schiacciataInCorso;
    <<< "dunk", schiacciataInCorso && punto.x*punto.x+punto.y*punto.y < 0.22*0.22 >>>;
}

// Find where the ball's path crosses the target plane. A goal crosses the goal line. A dunk crosses the hoop's horizontal plane from above.

// Measure u and v on the target plane.
fun vec2 crossing(float t, vec2 before, vec2 after) {
    return before + t*(after-before);
}

8.5 => float beforeX;
11.0 => float afterX;
10.0 => float door;
if (beforeX < door && afterX >= door) {
    (door-beforeX)/(afterX-beforeX) => float t;
    crossing(t,@(1.0,1.3),@(2.0,1.8)) => vec2 point;
    <<< "goal", point.x > 0 && point.x < 3 && point.y > 0 && point.y < 2, point >>>;
}

3.4 => float beforeY;
2.8 => float afterY;
3.05 => float rim;
if (beforeY > rim && afterY <= rim) {
    (rim-beforeY)/(afterY-beforeY) => float t;
    crossing(t,@(0.1,0.12),@(0.05,0.04)) => vec2 point;
    // Require the dunk state to distinguish a dunk from a shot.
    1 => int dunkInProgress;
    <<< "dunk", dunkInProgress && point.x*point.x+point.y*point.y < 0.22*0.22 >>>;
}

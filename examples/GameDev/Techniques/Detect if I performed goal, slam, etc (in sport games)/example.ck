// Soccer scores when the entire ball crosses into the net through the goal mouth.
// Basketball scores when the ball descends through the hoop and fully clears the rim.
0.11 => float soccerRadius;
10.0 => float goalLine;
0 => int throughGoal => int soccerScore;

fun int goalMouth(vec3 center, float radius) {
    return center.z-radius >= -3.66 && center.z+radius <= 3.66
        && center.y-radius >= 0.0 && center.y+radius <= 2.44;
}

fun void soccerStep(vec3 before, vec3 after) {
    goalLine + soccerRadius => float fullCrossing;
    if (after.x < before.x) 0 => throughGoal;
    if (before.x < goalLine && after.x >= goalLine)
        goalMouth(before+(after-before)*((goalLine-before.x)/(after.x-before.x)),soccerRadius) => throughGoal;
    if (throughGoal && before.x < fullCrossing && after.x >= fullCrossing) {
        before+(after-before)*((fullCrossing-before.x)/(after.x-before.x)) => vec3 center;
        if (goalMouth(center,soccerRadius)) soccerScore++;
        0 => throughGoal;
    }
}

fun int passesRim(vec3 before, vec3 after, float height, float clearance) {
    if (before.y <= height || after.y > height) return 0;
    before + (after-before)*((height-before.y)/(after.y-before.y)) => vec3 center;
    return center.x*center.x + center.z*center.z <= clearance*clearance;
}

3.05 => float rimHeight;
0.12 => float basketballRadius;
0.23-basketballRadius => float clearance;
0 => int throughRim => int basketballScore;
fun void basketStep(vec3 before, vec3 after) {
    if (after.y > before.y) 0 => throughRim;
    if (passesRim(before,after,rimHeight,clearance)) 1 => throughRim;
    if (throughRim && before.y > rimHeight-basketballRadius && after.y <= rimHeight-basketballRadius) {
        if (passesRim(before,after,rimHeight-basketballRadius,clearance)) basketballScore++;
        0 => throughRim;
    }
}

soccerStep(@(9.5,1.0,0.0),@(10.05,1.0,0.1));
<<< "Soccer before whole ball crosses", soccerScore >>>;
soccerStep(@(10.05,1.0,0.1),@(10.4,1.0,0.2));
<<< "Soccer in the net", soccerScore >>>;
soccerStep(@(10.4,1.0,0.2),@(10.7,1.0,0.3));
<<< "Soccer subsequent movement leaves score", soccerScore >>>;
soccerStep(@(9.5,1.0,3.8),@(10.4,1.0,3.8));
<<< "Soccer wide leaves score", soccerScore >>>;
soccerStep(@(9.5,2.5,0.0),@(10.4,2.5,0.0));
<<< "Soccer over the crossbar leaves score", soccerScore >>>;

basketStep(@(0.03,3.3,0.01),@(0.04,3.0,0.01));
<<< "Basketball before whole ball clears", basketballScore >>>;
basketStep(@(0.04,3.0,0.01),@(0.04,2.8,0.01));
<<< "Basketball through the hoop", basketballScore >>>;
basketStep(@(0.04,2.8,0.01),@(0.04,2.5,0.01));
<<< "Basketball subsequent movement leaves score", basketballScore >>>;
basketStep(@(0.2,3.3,0.0),@(0.2,2.8,0.0));
<<< "Basketball rim miss leaves score", basketballScore >>>;
basketStep(@(0.02,2.8,0.0),@(0.02,3.3,0.0));
<<< "Basketball upward pass leaves score", basketballScore >>>;

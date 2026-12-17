// Update population, jobs, and the budget each month. Use c to build houses and l to build a lab. Tax revenue depends on how many residents have jobs.

"clc.l..." => string moves;
if (me.args()) me.arg(0) => moves;
12 => int money;
2 => int houses;
1 => int labs;
2 => int residents;
for (0 => int i; i < moves.length(); i++) {
    moves.charAt(i) => int t;
    if (t==99 && money>=5) {
        houses++;
        5 -=> money;
    }
    if (t==108 && money>=7) {
        labs++;
        7 -=> money;
    }
    Math.min(2*houses,residents+1) $ int => residents;
    Math.min(3*labs,residents) $ int => int occupied;
    2*occupied-houses-labs +=> money;
    <<< "month, residents, workers, budget",i+1,residents,occupied,money >>>;
}

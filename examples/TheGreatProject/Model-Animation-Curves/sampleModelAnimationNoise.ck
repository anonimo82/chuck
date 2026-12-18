// BLD-44.05: sample continuous seeded noise for an animation channel.
@import "../../../tools/multimedia/model/ModelCurveDriver.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

ModelCurveDriver driver;

driver.noise(0.25,2,42)=>float a;
driver.noise(0.3,2,42)=>float b;
check(a>=-1 && a<=1 && a==driver.noise(0.25,2,42) && a!=b,"verify the sampled values");
<<< "result",a,b >>>;

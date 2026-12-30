Event notification;
0 => int delivered;
fun void receive() {
    notification => now;
    delivered++;
}
fun void require(int ok, string step) {
    if(!ok) {
        <<< "POC_FAIL", step, PocQt.failed() >>>;
        me.exit();
    }
    <<< "POC_CHECK", step >>>;
}
require(Type.find("PocQt")!=null && Type.find("GG")==null &&
        Type.find("RasterImage")==null && Type.find("MediaJSON")==null, "isolated types");
require(PocQt.start(), "activate Qt");
repeat(500) {
    if(PocQt.ready() || PocQt.failed()) break;
    10::ms => now;
}
require(PocQt.ready() && !PocQt.failed() && PocQt.command(1), "submit show");
repeat(500) {
    if(PocQt.visible() || PocQt.failed()) break;
    10::ms => now;
}
require(PocQt.visible() && PocQt.generation()==1 && PocQt.clicks()==0, "widget visible");
require(PocQt.requestAdapter(1)== -1, "ChuGL unavailable");
require(PocQt.requestAdapter(2)== -1, "raster unavailable");
require(PocQt.requestAdapter(0)==0, "invalid adapter ID");
spork ~ receive();
1::ms => now;
require(PocQt.eventOnce(notification), "submit click");
repeat(500) {
    if((delivered && PocQt.eventSent()==1) || PocQt.failed()) break;
    10::ms => now;
}
require(PocQt.clicks()==1 && delivered==1 && PocQt.eventSent()==1, "button to VM Event");
require(PocQt.releaseEventAfterDelivery(), "release event");
require(PocQt.visible() && PocQt.generation()==1 && !PocQt.failed() &&
        !PocQt.overflow() && !PocQt.rejected(), "healthy after refusal");
<<< "POC_AUTONOMY_OK" >>>;

// Startup only. No widgets, event delivery or audio tests.
if(!PocQt.start()) {
    <<< "POC_FAIL: hook activation" >>>;
    me.exit();
}
repeat(500) {
    if(PocQt.failed()) break;
    if(PocQt.ready() && PocQt.ticks()>0) {
        <<< "POC_QPA_READY" >>>;
        me.exit();
    }
    10::ms => now;
}
<<< "POC_FAIL: Qt startup", PocQt.failed() >>>;

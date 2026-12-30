fun void check(int ok) {
    if(!ok || PocQt.failed()) {
        <<< "POC_FAIL", PocQt.generation(), PocQt.ack(), PocQt.failed() >>>;
        me.exit();
    }
}
fun void send(int code) {
    PocQt.ack()+1 => int target;
    check(PocQt.command(code));
    for(0 => int attempt; attempt < 2000; attempt++) {
        if(PocQt.ack()==target) return;
        5::ms => now;
    }
    check(0);
}
Event notification;
0 => int delivered;
0 => int submitted;
fun void receiver() {
    notification => now;
    delivered++;
}
fun void sender() {
    PocQt.eventOnce(notification) => submitted;
    60::second => now;
}
check(PocQt.start());
1::second => now;
check(PocQt.ready());
300 => int expected;
if(me.args()==0) {
    send(6);
    spork ~ receiver();
    spork ~ sender() @=> Shred @ transient;
    10::ms => now;
    check(submitted && !PocQt.eventSent());
    transient.id() => int id;
    check(Machine.remove(id)==id);
    check(!PocQt.eventSent() && PocQt.command(7));
    500::ms => now;
    check(delivered==1 && PocQt.eventSent()==1 && PocQt.releaseEventAfterDelivery());
    <<< "EVENT_OK" >>>;
    302 => expected;
} else {
    <<< "CONTROL_NO_EVENT" >>>;
}
for(1 => int i; i<=100; i++) {
    send(1);
    send(3);
    check(PocQt.generation()==i);
    send(2);
    10::ms => now;
    check(!PocQt.visible() && !PocQt.dialogVisible());
}
check(PocQt.ack()==expected && !PocQt.overflow() && !PocQt.rejected());
<<< "CYCLES_OK", PocQt.generation(), PocQt.ack() >>>;

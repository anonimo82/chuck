// Exercise a failed submission and retry, or cancel before GUI delivery.
fun void require(int ok) {
    if(!ok || PocQt.failed()) {
        <<< "POC_FAIL", PocQt.ack(), PocQt.failed() >>>;
        me.exit();
    }
}
Event notice;
0 => int delivered;
fun void waitForNotice() {
    notice => now;
    delivered++;
}
require(PocQt.start());
1::second => now;
require(PocQt.ready() && PocQt.command(6));
500::ms => now;
require(PocQt.ack()==1);
spork ~ waitForNotice() @=> Shred @ receiver;
1::ms => now;
if(me.args() && me.arg(0)=="retry") {
    for(0 => int i; i<127; i++) require(PocQt.command(4));
    require(!PocQt.eventOnce(notice) && PocQt.overflow()==1);
    require(PocQt.command(7));
    500::ms => now;
    require(PocQt.ack()==128 && PocQt.eventOnce(notice));
    500::ms => now;
    require(PocQt.eventSent()==1 && delivered==1);
    require(PocQt.releaseEventAfterDelivery());
    require(!PocQt.releaseEventAfterDelivery());
    <<< "RETRY_OK" >>>;
} else {
    require(PocQt.eventOnce(notice));
    receiver.id() => int id;
    require(Machine.remove(id)==id);
    require(!PocQt.eventSent() && !delivered);
    <<< "CANCEL_PENDING" >>>;
}

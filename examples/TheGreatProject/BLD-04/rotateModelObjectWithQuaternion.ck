// BLD-04.05: apply quaternion orientation via transform bridge.
@import "../../../tools/multimedia/model/ModelSceneBridge.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GGen node;
[0.0,0.0,0.0,0.0,0.0,Math.sin(pi/4),Math.cos(pi/4),1.0,1.0,1.0] @=> float transform[];
ModelSceneBridge.applyTransform(node,transform);
node.posLocalToWorld(@(1,0,0))=>vec3 axis;
check(Math.fabs(axis.x)<0.00001 && Math.fabs(axis.y-1)<0.00001,"verify the scene state");
<<< "result",axis >>>;

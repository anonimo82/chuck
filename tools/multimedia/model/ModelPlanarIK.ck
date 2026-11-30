@import "ModelIO";

public class ModelPlanarIK {
    fun static int planar(float matrix[]) {
        return Math.fabs(matrix[2])<0.00001 && Math.fabs(matrix[6])<0.00001 &&
               Math.fabs(matrix[8])<0.00001 && Math.fabs(matrix[9])<0.00001 &&
               Math.fabs(matrix[10]-1.0)<0.00001 &&
               Math.fabs(matrix[0]-matrix[5])<0.00001 &&
               Math.fabs(matrix[1]+matrix[4])<0.00001 &&
               Math.fabs(matrix[0]*matrix[0]+matrix[4]*matrix[4]-1.0)<0.00001;
    }

    fun static float degrees(float angle) {
        angle*180.0/pi => float value;
        return value-360.0*Math.floor((value+180.0)/360.0);
    }

    // Target is in the first joint's parent space. Limits are local Z degrees.
    fun static int solve(Model3D model, int mesh, int tip, vec2 target,
                         int bend, vec2 rootLimit, vec2 jointLimit) {
        if(model==null || (bend!=1 && bend!= -1) ||
           !(Math.fabs(target.x)<=1e9 && Math.fabs(target.y)<=1e9) ||
           !(rootLimit.x>= -180.0 && rootLimit.y<=180.0 && rootLimit.x<=rootLimit.y) ||
           !(jointLimit.x>= -180.0 && jointLimit.y<=180.0 && jointLimit.x<=jointLimit.y))
            return 0;
        model.boneParent(mesh,tip) => int joint;
        if(joint<0) return 0;
        model.boneParent(mesh,joint) => int root;
        if(root<0) return 0;
        float base[16], middle[16], end[16];
        if(!model.exportNodeLocalMatrix(model.boneNodeIndex(mesh,root),base) ||
           !model.exportNodeLocalMatrix(model.boneNodeIndex(mesh,joint),middle) ||
           !model.exportNodeLocalMatrix(model.boneNodeIndex(mesh,tip),end) ||
           !planar(base) || !planar(middle) || middle[11]!=0.0 || end[11]!=0.0) return 0;

        @(middle[3],middle[7]) => vec2 first;
        @(end[3],end[7]) => vec2 last;
        target-@(base[3],base[7]) => vec2 delta;
        first.magnitude() => float a;
        last.magnitude() => float b;
        delta.magnitude() => float distance;
        if(!(a>0.000001 && b>0.000001 && distance>0.000001)) return 0;
        (distance*distance-a*a-b*b)/(2.0*a*b) => float cosine;
        if(cosine< -1.000001 || cosine>1.000001) return 0;
        bend*Math.acos(Math.max(-1.0,Math.min(1.0,cosine))) => float angle;

        Math.atan2(first.y,first.x) => float direction;
        degrees(Math.atan2(delta.y,delta.x)-Math.atan2(b*Math.sin(angle),a+b*Math.cos(angle))
                -direction) => float rootAngle;
        degrees(angle+direction-Math.atan2(last.y,last.x)) => float jointAngle;
        if(rootAngle<rootLimit.x || rootAngle>rootLimit.y ||
           jointAngle<jointLimit.x || jointAngle>jointLimit.y) return 0;
        return model.setBonePose(mesh,root,base[3],base[7],base[11],0.0,0.0,rootAngle) &&
               model.setBonePose(mesh,joint,middle[3],middle[7],0.0,0.0,0.0,jointAngle);
    }
}

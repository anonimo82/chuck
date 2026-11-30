@import "ChuGL";
@import "./ModelCurveDriver.ck";
@import "./ModelSceneCollection.ck";

public class ModelTransformConstraints {
    fun static int copyLocal(GGen driven, GGen target, int channels) {
        if(driven==null || target==null || channels<1 || channels>7) return 0;
        target.pos() => vec3 position;
        target.rot() => vec3 rotation;
        target.sca() => vec3 scale;
        if(!ModelSceneCollection.validPlacement(position) ||
           !ModelSceneCollection.validPlacement(rotation) ||
           !ModelSceneCollection.validPlacement(scale)) return 0;
        if(channels&1) driven.pos(position);
        if(channels&2) driven.rot(rotation);
        if(channels&4) driven.sca(scale);
        return 1;
    }

    fun static int moveWorld(GGen driven, vec3 position) {
        if(driven==null || !ModelSceneCollection.validPlacement(position)) return 0;
        if(driven.parent()!=null) {
            driven.parent().scaWorld() => vec3 scale;
            if(!(Math.fabs(scale.x)>1e-8 && Math.fabs(scale.y)>1e-8 &&
                 Math.fabs(scale.z)>1e-8) || !ModelSceneCollection.validPlacement(scale)) return 0;
        }
        driven.posWorld(position);
        return 1;
    }

    fun static int follow(GGen driven, GGen target, vec3 offset) {
        if(target==null || target==driven || !ModelSceneCollection.validPlacement(offset))
            return 0;
        return moveWorld(driven,target.posWorld()+offset);
    }

    fun static int limitDistance(GGen driven, GGen target, float minimum, float maximum) {
        if(driven==null || target==null || target==driven ||
           !(minimum>=0.0 && maximum>=minimum && maximum<=1e9)) return 0;
        target.posWorld() => vec3 center;
        driven.posWorld()-center => vec3 delta;
        delta.magnitude() => float distance;
        if(!(distance<=1e9)) return 0;
        if(distance>=minimum && distance<=maximum) return 1;
        if(distance<=1e-8) return 0;
        Math.max(minimum,Math.min(maximum,distance)) => float radius;
        return moveWorld(driven,center+delta*(radius/distance));
    }

    fun static int orient(GGen driven, GGen target, vec3 up) {
        if(driven==null || target==null || target==driven ||
           !ModelSceneCollection.validPlacement(up)) return 0;
        target.posWorld() => vec3 point;
        point-driven.posWorld() => vec3 direction;
        direction.magnitude()*up.magnitude() => float lengths;
        if(!(lengths>1e-8 && lengths<=1e19) ||
           !ModelSceneCollection.validPlacement(point)) return 0;
        (direction.x*up.x+direction.y*up.y+direction.z*up.z)/lengths => float cosine;
        if(!(Math.fabs(cosine)<0.99999)) return 0;
        driven.lookAt(point,up);
        return 1;
    }

    fun static int curvePosition(GGen driven, int axis, ModelCurveDriver driver,
                                 KeyframeCurve curve, float time, int outside) {
        if(driven==null || driver==null || axis<0 || axis>2) return 0;
        driver.sample(curve,time,outside) => float value;
        if(!(Math.fabs(value)<=1e9)) return 0;
        driven.pos() => vec3 position;
        if(axis==0) value => position.x;
        else if(axis==1) value => position.y;
        else value => position.z;
        driven.pos(position);
        return 1;
    }
}

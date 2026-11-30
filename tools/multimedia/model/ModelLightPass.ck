@import "./ModelUVBake.ck";

public class ModelLightPass {
    // Component 0 is ambient, 1 diffuse, 2 emissive and 3 specular.
    fun static GGen build(GMesh mesh, int component, Texture source, vec3 tint) {
        if(component<0 || component>3) return null;
        return ModelUVBake.view(mesh,component+4,source,tint);
    }
}

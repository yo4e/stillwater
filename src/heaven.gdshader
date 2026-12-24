shader_type sky;
uniform sampler2D heavens : source_color, filter_linear_mipmap, repeat_enable;
const vec3 sun=vec3(0.5026,0.43837,-0.74517);
void sky(){
    vec3 d=EYEDIR;
    float y=clamp(d.y,0.,.999999);
    float dx=sin(TIME*.006)*.005;
    vec2 tc=vec2(.5+atan(d.x,-d.z)*.159154943+dx,acos(y)*.63661977);
    // Avoid the longitude seam picking a blurry mip at the south meridian.
    vec3 s=textureLod(heavens,vec2(tc.x,clamp(tc.y,.002,.998)),.12).rgb;
    float r=length(sun-d);
    vec3 tint=vec3(1.,.78,.49);
    s+=tint*(.145*exp(-5.6*r)+.20*exp(-25.*r)+1.1*(1.-smoothstep(.009,.012,r)));
    COLOR=s;
}

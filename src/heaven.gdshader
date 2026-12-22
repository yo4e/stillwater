shader_type sky;
uniform sampler2D heavens : source_color, filter_linear_mipmap, repeat_enable;
const vec3 sun=vec3(0.5026,0.43837,-0.74517);
void sky(){
    vec3 d=EYEDIR;
    float y=clamp(d.y,0.,.999999);
    float dx=sin(TIME*.006)*.005;
    vec2 tc=vec2(.5+atan(d.x,-d.z)*.159154943+dx,acos(y)*.63661977);
    vec3 s=texture(heavens,vec2(tc.x,min(.998,tc.y))).rgb;
    float r=length(sun-d);
    vec3 tint=vec3(1.,.75,.44);
    s+=tint*(.15*exp(-6.*r)+.19*exp(-29.*r)+1.1*(1.-smoothstep(.011,.013,r)));
    COLOR=s;
}

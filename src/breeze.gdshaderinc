// Position along the wind axis in metres, peak strength, scene time.
uniform vec3 weather = vec3(-42.0, 1.0, 0.0);
const vec2 flow = vec2(.28, .96);
const vec3 sun = vec3(.5026, .43837, -.74517);

// A faster rise and a longer tail. The lake retains the swell after the trees settle.
float passing_wind(vec2 p, float tail) {
    float d = weather.x - dot(p, flow);
    return weather.y * smoothstep(-12., 0., d) * (1. - smoothstep(0., tail, d));
}

// Thin scattering at the base of the far trees, especially looking into the sun.
float low_haze(float dist, float height, float glare) {
    return smoothstep(9., 36., dist) * (1. - smoothstep(.1, 5.6, height))
        * (.078 + .139 * glare);
}

uniform sampler2D sunprint : filter_linear_mipmap,repeat_disable;

// Two taps through the sunlit air in front of a vertex. Light shafts depend on
// the canopy and angle to the sun. The second tap uses a wider cone of light.
float sun_air(vec3 eye, vec3 point) {
    vec3 v=point-eye;
    float dist=length(v);
    vec3 dir=v/max(.001,dist);
    float glare=smoothstep(.55,.99,dot(dir,sun));
    if(glare<.01 || eye.y<0. || dist<1.) return 0.;
    float reach=min(dist,13.);
    vec2 origin=(eye.xz-eye.y*sun.xz/sun.y)/64.+.5;
    vec2 step_uv=(dir.xz-dir.y*sun.xz/sun.y)*reach/64.;
    float a=textureLod(sunprint,origin+step_uv*.35,2.4).r;
    float b=textureLod(sunprint,origin+step_uv*.79,3.4).r;
    return (.56*a+.44*b)*glare*glare*smoothstep(1.,13.,reach);
}

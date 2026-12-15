shader_type spatial;
render_mode cull_disabled, specular_disabled;
void vertex() {
    VERTEX.z+=UV.x*.12*sin(UV.x*6.8-TIME*3.);
    VERTEX.y+=UV.x*.055*sin(UV.x*5.-TIME*2.);
}
void fragment() {
    float d=abs(UV.x-.4)+abs(UV.y-.5)*.57;
    float trim=step(min(UV.y,1.-UV.y),.061);
    float diamond=1.-smoothstep(.012,.027,abs(d-.145));
    ALBEDO=mix(vec3(.015,.245,.244),vec3(1.,.67,.105),max(max(trim,diamond),step(UV.x,.083)));
    if (!FRONT_FACING) NORMAL=-NORMAL;
}

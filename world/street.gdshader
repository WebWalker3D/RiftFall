// Copyright (c) 2026 Blaine Bouvier
// SPDX-License-Identifier: CPAL-1.0
//
// The contents of this file are subject to the Common Public Attribution License Version 1.0
// (the "License"); you may not use this file except in compliance with the License. You may
// obtain a copy of the License at https://opensource.org/license/CPAL-1.0. The License is
// based on the Mozilla Public License Version 1.1 but Sections 14 and 15 have been added to
// cover use of software over a computer network and provide for limited attribution for the
// Original Developer. In addition, Exhibit A has been modified to be consistent with Exhibit
// B.
// Software distributed under the License is distributed on an "AS IS" basis, WITHOUT WARRANTY
// OF ANY KIND, either express or implied. See the License for the specific language governing
// rights and limitations under the License.
// The Original Code is Riftfall.
// The Original Developer is the Initial Developer.
// The Initial Developer of the Original Code is Blaine Bouvier. All portions of the code
// written by Blaine Bouvier are Copyright (c) 2026 Blaine Bouvier. All Rights Reserved.

shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D asphalt : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 pos;

// A stratified grid gives each drop a different position and impact time.
// The two concentric wave fronts only perturb standing water.
vec2 impact(vec2 p) {
	vec3 r = fract(floor(p).xyx*vec3(.1031,.1030,.0973));
	r += dot(r,r.yzx+33.33);
	r = fract((r.xxy+r.yzz)*r.zyx);
	float age = fract(TIME*1.84+r.z);
	vec2 delta = fract(p)-.25-r.xy*.5;
	float d = length(delta);
	float edge = (d-.235*age)*41.;
	float ridge = sin(edge*2.47)*(1.-smoothstep(.1,2.64,abs(edge)));
	return delta*ridge*(1.-age)*smoothstep(.0,.16,age);
}

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec2 p = pos.xz;
	vec2 grid = abs(mod(p+30.,60.)-30.);
	grid += step(vec2(188.),abs(p))*50.;
	bool north = grid.x < grid.y;
	float x = min(grid.x,grid.y);
	float z = max(grid.x,grid.y);
	float run = north?p.y:p.x;
	float lane = north?p.x:p.y;
	float d = texture(grain,p*.058).r;
	float rock = texture(grain,p*.36).r;
	float grainy = texture(grain,p*.97).r;
	float flecks = texture(grain,p*3.48).r;
	float ripple = texture(grain,p*vec2(1.38,.53)+vec2(.012,.02)*TIME).r;
	float noise = d*.48+rock*.25+grainy*.17+flecks*.1;
	float puddle = 1.-smoothstep(.406,.58,noise);
	vec3 aggregate = texture(asphalt,p*.267+vec2(.018,-.035)*rock).rgb;
	vec3 grit = texture(asphalt,vec2(p.y,-p.x)*.688).rgb;
	float stone = dot(aggregate*.7+grit*.3,vec3(.81,1.59,.60));
	vec3 tar = aggregate*vec3(.168,.233,.302)*(.32+stone*.43)*(noise+.53);
	tar *= 1.-puddle*.6;
	float lane_wear = 0.;
	vec3 lines = vec3(0.);
	if (x<7.56) {
		// Double center lines, worn stop lines, crosswalk and recessed drainage.
		float paint = smoothstep(.26,.52,rock*.33+grainy*.26+flecks*.41);
		float marks = step(abs(x-3.42),.066)*step(mod(run,5.8),2.32);
		marks += step(abs(x-6.72),.09);
		marks += step(abs(z-10.52),.15);
		if(z>10.31) {
			lines = vec3(.6,.68,.73)*marks;
			lines += vec3(.99,.47,.047)*step(abs(x-.17),.067);
		} else if(z>8.0 && z<9.93) {
			lines = vec3(.54,.61,.68)*step(mod(lane,.92),.51)*step(x,6.56);
		}
		// Directional arrows just before the stop line.
		float orient = north ? -1. : 1.;
		float t = mod(run*orient*sign(mod(lane+30.,60.)-30.)+30.,60.)-30.;
		float align = abs(x-1.81);
		float arrow = step(align,.15)*step(-19.,t)*step(t,-17.19);
		arrow += step(-17.31,t)*step(t,-15.8)*step(align,(-15.8-t)*.6);
		lines += vec3(.58,.61,.68)*min(arrow,1.);
		lines *= paint*smoothstep(.25,.57,grainy*.36+flecks*.64);
		lines *= .08+.68*smoothstep(.36,1.14,stone);
		// Vehicle tracks, patched seams and storm drain ironwork
		float pair = abs(abs(x-1.75)-.75);
		lane_wear = 1.-smoothstep(.09,.196,pair+.083*(grainy-.5));
		tar *= 1.-.35*lane_wear;
		float patch = abs(fract((run+d*.094+grainy*.038)*.0833)-.5);
		tar *= .56+.44*smoothstep(.001,.005,patch);
		vec2 hole = vec2(x-5.78,mod(run,30.)-12.43);
		float rim = length(hole);
		if (rim<.65) {
			float drain = step(.06,mod(hole.x+hole.y,.097))*step(.05,mod(hole.x-hole.y,.097));
			drain += step(.577,rim)+step(rim,.528)*step(.487,rim);
			tar = vec3(.052,.066,.084)*(.48+drain);
		}
		tar *= .83+.17*smoothstep(.22,.57,abs(mod(x+.11,2.)-1.));
		if(x>7.17) {
			tar *= .23+.34*step(.076,mod(run,.14));
		}
	} else {
		vec2 tile = fract(p/vec2(2.25,1.5));
		vec2 gap = min(tile,1.-tile);
		tar *= (1.54+rock*.29)*(.45+.55*smoothstep(.001,.024,min(gap.x,gap.y)));
		if(x < 7.91) {
			tar *= 1.6+step(1.,mod(run,2.));
		}
	}
	// Break up pools of reflected signage along the wet street. Camera-dependent
	// streaks persist even with screen space reflections disabled.
	vec3 ray = normalize(pos - CAMERA_POSITION_WORLD);
	vec2 facing = north?ray.xz:ray.zx;
	float side = mod(lane+30.,60.)-30.;
	float s = sign(facing.x);
	float reach = (10.*s-side)/max(.11,abs(facing.x))*s;
	float refl = run + facing.y*reach + (grainy-.5)*1.6+(rock-.5)*1.4;
	float stretch = (1.-smoothstep(7.,32.,abs(reach*ray.y)))*smoothstep(.06,.36,abs(facing.x));
	float lamps = pow(max(0.,cos((refl+2.)*.314)),12.);
	float panel = pow(max(0.,cos(refl*.162)),4.);
	vec3 led = mix(vec3(.01,.55,.77),vec3(1.,.105,.014),step(.0,s));
	vec3 glow = (led*panel*.61+lamps*vec3(.5,.49,.55)) * stretch;
	glow += vec3(.7,.138,.037)*pow(max(0.,-ray.z),85.)*(1.-smoothstep(0.,.43,abs(ray.y)));
	glow *= (.067+puddle*.84)*(flecks+.35)*(.11+smoothstep(.2,.92,1.-abs(ray.y)));
	glow *= mix(.52,1.,smoothstep(.14,.45,rock));
	glow *= 1.-smoothstep(7.7,10.6,x);
	ALBEDO = tar+lines;
	EMISSION = glow;
	float wet = clamp(puddle+.18*lane_wear,.0,1.);
	METALLIC = mix(.08,.28,wet);
	ROUGHNESS = clamp(.54-.41*wet+(stone-1.)*.13,.105,.86);
	float close = 1.-smoothstep(4.,15.,distance(pos,CAMERA_POSITION_WORLD));
	vec2 rings = vec2(0.);
	if (close>0.) {
		rings = (impact(p*2.71)+impact(p.yx*1.9+.914).yx)*close;
	}
	vec2 detail = vec2(grainy-.5,flecks-.5)*.138+vec2(aggregate.r-grit.r,grit.g-.315)*.22;
	vec2 agitation = vec2(grainy-.5,ripple-.5)*.074 + rings*.69;
	NORMAL_MAP = vec3(.5+mix(detail,agitation,wet),1.);
	CLEARCOAT = wet*.38;
	CLEARCOAT_ROUGHNESS = .12;
}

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
uniform sampler2D cladding : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool floor_plate = false;
varying vec3 world;
varying vec3 norms;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	norms = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
}

// Intersect the reflected eye ray with the actual four walls. Broken puddles
// can still reflect the furnaces when screen-space reflections are disabled.
vec3 mirror(vec3 ray, vec2 p, float wobble) {
	vec2 exit_t = (vec2(35.) - sign(ray.xz) * p) / max(vec2(.001), abs(ray.xz));
	float t = min(exit_t.x, exit_t.y);
	float h = -ray.y * t;
	float x = abs(exit_t.x < exit_t.y ? p.y + ray.z*t : p.x + ray.x*t) + wobble;
	vec3 lamp = exit_t.x < exit_t.y ? vec3(.01,.57,.74) : vec3(1.,.16,.022);
	float port = abs(mod(x, 8.) - 4.);
	float spill = 1. - smoothstep(.0, 2.4, port);
	float bands = 1. - smoothstep(.0, .56, abs(port - 1.6));
	float arch = 1. - smoothstep(.0, 4.5, x);
	float grate = 1. - smoothstep(.32, .65, abs(mod(h + wobble, 1.8) - .9));
	vec3 glow = lamp * (arch + bands*.57 + spill*.42);
	glow += vec3(1.,.118,.01) * spill * (.65+grate*.48);
	return glow * (1. - smoothstep(4., 23., h)) * (1. - smoothstep(.51,.94,-ray.y));
}

void fragment() {
	vec2 p = norms.y > .6 ? world.xz : (norms.z > .6 ? world.xy : world.zy);
	float stain = texture(grain, p*.051).r;
	float rust = texture(grain, p*.23).r;
	float steel = texture(grain, p*vec2(.48, 1.68)).r;
	float grit = texture(grain, p*3.1).r;
	float wear = stain*.47 + rust*.32 + steel*.16 + grit*.05;
	float corrosion = smoothstep(.54,.7,wear);

	// Clipped plate corners, black recessed channels, polished bevels and
	// paired steel fasteners. Fade the smallest cuts before they alias.
	vec2 tile = floor_plate ? vec2(2., 2.8) : vec2(1.25, 1.9);
	vec2 edge = abs(mod(p + tile*.5, tile) - tile*.5);
	float dist = min(min(edge.x,edge.y), (edge.x + edge.y - .155) * .707);
	float footprint = clamp(fwidth(dist),.006,.12);
	float panel = smoothstep(.012, .041 + footprint, dist);
	float bevel = panel - smoothstep(.041, .072 + footprint, dist);
	float lip = 1. - smoothstep(.004, .013 + footprint, abs(dist - .106));
	float bolt = length(edge - vec2(.18));
	float nut = 1. - smoothstep(.023,.04 + footprint,bolt);
	float hole = 1. - smoothstep(.042,.062 + footprint,bolt);
	vec3 metal = mix(vec3(.027,.046,.071), vec3(.16,.18,.21), stain);
	metal *= .46 + steel*.49 + grit*.5;
	metal = mix(metal,texture(cladding,p * vec2(.167,-.167)).rgb, floor_plate ? .38 : .83);
	metal = mix(metal, vec3(.18,.064,.026) * (.25 + rust),corrosion*.74);
	metal *= .14 + .86*panel + bevel*1.6 - lip*.59;
	metal = mix(metal, vec3(.008,.012,.02), hole) + vec3(.25,.27,.28)*nut;
	float polish = 1. - smoothstep(.405,.527, wear);
	float puddle = 0.;
	vec3 glow = vec3(0.);
	float drain = 0.;
	if (floor_plate && norms.y > .8) {
		// Long cooling trenches, dashed hazard paint, a graduated central
		// seal and darker footings for the four square towers.
		vec2 ap = abs(p);
		float span = min(ap.x, ap.y);
		float run = max(ap.x, ap.y);
		float lane = abs(span - 4.);
		float aa = clamp(fwidth(lane), .01, .12);
		drain = (1.-smoothstep(.19,.2 + aa,lane)) * smoothstep(4.,5.,run);
		float slat = smoothstep(.022,.025 + aa, abs(fract(run*4.) - .5)*.25);
		float frame = 1. - smoothstep(.009, .027+aa, abs(lane-.21));
		metal *= 1. + frame*.8 - drain*(.36 + slat*.59);
		glow += vec3(.32,.05,.003)*drain*slat*(.27 + rust*.64);
		float paint = (1.-smoothstep(.12,.125 + aa,abs(span - 5.65))) * smoothstep(5.6,6.,run);
		paint *= smoothstep(.13,.15+aa,abs(fract(run*1.25 - span) - .5));
		float r = length(p);
		float radial = 1. - smoothstep(.016,.045+aa, abs(abs(r-4.82)-.09));
		float dial = 1.-smoothstep(.11,.13+aa,abs(r-5.5));
		dial *= smoothstep(.70,.86,cos(atan(p.y,p.x)*96.));
		float flakes = smoothstep(.35,.56,grit*.54+steel*.46);
		metal = mix(metal,vec3(.52,.223,.047),clamp((paint + radial + dial)*flakes,0.,1.));
		float occlusion = smoothstep(2.49,3.52,max(abs(ap.x-12.),abs(ap.y-12.)));
		metal *= mix(.26,1.,occlusion);
		puddle = polish * (.25 + panel*.75) * (1. - drain);
		vec3 ray = normalize(world - CAMERA_POSITION_WORLD);
		float jitter = (rust-.5)*2.4 + (steel-.5)*3.2 + (grit-.5)*1.35;
		glow += mirror(ray,p,jitter) * (.026 + puddle*.59) * (.3+grit) * occlusion;
	}
	ALBEDO = metal * (1. - puddle*.5);
	EMISSION = glow;
	ROUGHNESS = clamp(.54 + .38*(steel-.5) + corrosion*.21 - bevel*.31 - .38*puddle,.095,.9);
	METALLIC = .64 - corrosion*.42 - puddle*.25;
	NORMAL_MAP = vec3(.5 + (vec2(steel,grit)-.5)*(.23-puddle*.17) + bevel*.16,1.);
}

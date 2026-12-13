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
uniform sampler2D signs : repeat_disable, filter_linear_mipmap;
varying vec3 pos;
varying vec3 surface;
varying flat vec4 paint;

float hash(vec2 p) {
	vec3 p3 = fract(p.xyx * .1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	surface = (MODEL_MATRIX * vec4(NORMAL, 0.)).xyz;
	paint = INSTANCE_CUSTOM;
}

void fragment() {
	int style = int(round(paint.w));
	vec3 n = normalize(surface);
	vec2 st = abs(n.y) > .71 ? pos.xz : vec2(abs(n.x) > .71 ? pos.z : pos.x,pos.y);
	vec3 color = paint.rgb;
	vec3 light = vec3(0.);
	float rough = .48;
	float metal = .43;
	vec2 face = fract(UV*vec2(3.,2.));
	vec2 edge = min(face,1.-face);
	float bevel = 1.-smoothstep(.0,.018,min(edge.x,edge.y));
	NORMAL_MAP = vec3(.5,.5,1.);
	if (style == 3) {
		light = color * (3.47+bevel*.92);
	} else if (style >= 10) {
		// Backlit screen printed signage, scanline grille and refresh streak
		vec2 board = face;
		float value = texture(signs, vec2(board.x,(float(style-10)+board.y)/16.)).r;
		float wave = .84 + .16*sin(UV.y*250.);
		float sweep = smoothstep(.96,1.,fract(UV.y*.3-TIME*.4));
		light = color*(.06+value*2.4)*(wave+sweep*.25);
		color = vec3(.02);
	} else {
		float dirt = texture(grain,st*vec2(.075,.042)).r;
		float grit = texture(grain,st*.83).r;
		float stain = texture(grain,st*vec2(.28,.016)).r;
		float flecks = texture(grain,st*3.35).r;
		float m = dirt*.39+grit*.22+stain*.29+flecks*.10;
		float rain = smoothstep(.24,.68,stain+.21*(grit-.5));
		float oxide = smoothstep(.57,.75,grit*.19+dirt*.48+stain*.33);
		color *= (m*1.57+.095);
		color = mix(color,vec3(.18,.059,.019),.82*oxide);
		rough = .28 + m*.36 + rain*.21;
		// Chipped paint, surface pitting and the irregular edge of worn plates
		float wear = smoothstep(.45,.73,grit*.52+flecks*.48);
		vec2 panel = fract(st/vec2(3.,1.92));
		vec2 near = min(panel,1.-panel);
		float cut = min(near.x,near.y);
		float screw = 1.-smoothstep(.008,.017,length(near-vec2(.027,.04)));
		float scratch = (1.-smoothstep(.008,.035,cut))*wear;
		float lip = .18*(1.-smoothstep(.009,.023,cut));
		vec2 bump = vec2(.5)+(vec2(grit,flecks)-.5)*.24;
		bump.y += rain*.05;
		if(style==1 && abs(n.y)<.71) {
			// Offices with projecting steel mullions and floor spandrels
			vec2 grid = st/vec2(1.25,2.95);
			vec2 g = fract(grid);
			float pane = step(.045,g.x)*step(g.x,.955)*step(.20,g.y)*step(g.y,.91);
			float rand = hash(floor(grid)+floor(pos.x+.5)*step(.71,abs(n.x))+floor(pos.z+.5)*step(.71,abs(n.z)));
			float room = hash(floor(grid/vec2(3.,1.)));
			color *= mix(1.,.33,pane);
			color += vec3(.054)*step(g.y,.032);
			rough = mix(rough,.2,pane);
			metal = mix(.27,.72,pane);
			vec3 lamp = mix(vec3(1.,.45,.155),vec3(.35,.72,1.),step(.49,room));
			light = lamp*(.016+1.42*step(.54,room)*rand*rand)*pane*mix(.19,1.,g.y);
			light *= mix(.76,1.,step(.3,fract(g.y*14.)));
			bump = mix(bump,vec2(.5),pane);
		} else if (style==2) {
			float slot = fract(st.y*4.);
			color *= .23+slot*.85;
			color += vec3(.084)*step(.94,slot);
			bump.y += (slot-.5)*.24;
		} else if(style==4) {
			float stripe = step(.5,fract((st.x+st.y*.72)*1.06));
			color *= .08+stripe;
			light = color*.33;
		} else if(style==5) {
			float steel = fract(st.x*.84);
			color *= .6+.42*step(.12,steel);
			color += vec3(.046)*step(.93,steel);
			float seam = fract(st.y*.283);
			color *= .62+.38*step(.035,seam);
			color += screw*.085+scratch*.061;
			bump.x += .19*(1.-smoothstep(.05,.18,steel));
			bump.y += .14*(1.-smoothstep(.0,.05,seam));
		} else {
			float line = smoothstep(.0,.017,cut);
			color *= (.26+line*.74);
			color += screw*.09+scratch*.18;
			bump -= lip*sign(panel-.5);
		}
		color += (.017+.12*wear)*bevel;
		color *= .46+.54*smoothstep(.0,3.4,pos.y);
		NORMAL_MAP = vec3(bump,1.);
	}
	ALBEDO = color;
	EMISSION = light;
	METALLIC = metal;
	ROUGHNESS = rough;
}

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
render_mode cull_disabled;

// Each rigid part has one draw surface. UV contains roughness and emission.
// UV2 distinguishes lacquer, glass, tires, brake lamps and reversing lights.
instance uniform vec3 enamel = vec3(.75,.024,.008);
instance uniform vec3 signals = vec3(0.);
varying vec3 local;
varying vec3 world;

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

// Reflections of shop lights projected onto a street canyon. Use world
// coordinates so lights travel along the flanks as a vehicle drives past.
vec3 shopfronts(vec3 dir) {
	vec2 block = mod(world.xz+30.,60.)-30.;
	bool north = abs(block.x)<abs(block.y);
	vec2 ray = north ? dir.xz : dir.zx;
	float lane = north ? block.x : block.y;
	float side = sign(ray.x);
	float reach = (10.-lane*side)/max(.18,abs(ray.x));
	float run = (north ? world.z : world.x) + ray.y*reach;
	float y = world.y + dir.y*reach;
	float ledge = abs(y-4.6);
	float awning = 1.-smoothstep(.05,.59,ledge);
	float frames = 1.-smoothstep(.045,.24,abs(mod(run,9.)-4.5));
	float rim = smoothstep(.17,.7,abs(ray.x)) * smoothstep(.8,2.6,y);
	rim *= 1.-smoothstep(8.,23.,y);
	vec3 sign_color = mix(vec3(.015,.85,1.),vec3(1.,.115,.047),step(0.,side));
	return rim * (sign_color*(1.2*awning+.39*frames+.08/(1.+ledge))
		+ vec3(.34,.5,.64)*max(0.,sin(run*1.1))*max(0.,cos(y*2.)));
}

float hash(vec3 p) {
	p = fract(p * vec3(.1031,.11369,.13787));
	p += dot(p, p.yxz + 19.19);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec3 base = pow(COLOR.rgb,vec3(2.2));
	float rough = UV.x;
	float glow = UV.y;
	float kind = UV2.x;
	float metal = rough<.45 ? .58 : .03;
	vec3 shine = vec3(0.);
	float coat = 0.;
	float reflectivity = .39;
	vec3 p = abs(local);
	float rim = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
	if (kind>.5 && kind<2.5) {
		bool glass = kind>1.5;
		// Beads only resolve close to the camera. Filter out flake noise at
		// distance to keep angular reflections stable on passing traffic.
		float fade = 1.-smoothstep(2.4,9.,length(VERTEX));
		vec3 grain = local*vec3(88.,63.,89.);
		float seed = hash(floor(grain));
		vec2 uv = fract(vec2(grain.x+grain.z,grain.y+grain.z))-.5;
		float bead = smoothstep(.83,.98,seed)*(1.-smoothstep(.05,.29,length(uv)))*fade;
		NORMAL = normalize(NORMAL+vec3(uv*bead*.72,0.));
		vec3 dir = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		coat = glass ? .14 : .26;
		metal = glass ? .14 : .36;
		reflectivity = glass ? .21 : .31;
		rough = max(.08,rough + fade*(seed-.5)*.065 - bead*.07);
		float shift = rim*rim;
		shine = shopfronts(dir)*(glass ? .91 : .41+.38*shift);
		vec3 neon = mix(vec3(.021,.41,.67),vec3(.69,.099,.019),step(0.,dir.x));
		float strip = exp(-26.*abs(dir.y-.23-.08*cos(.91*world.z)));
		shine += neon*strip*(glass ? .9 : .5);
		shine += mix(vec3(.04,.083,.137),vec3(.28,.08,.035),smoothstep(.15,.95,-dir.z))*shift;
		if (glass) {
			base *= .56 + .43*smoothstep(.86,1.46,local.y);
			shine += vec3(.025,.073,.117)*max(0.,dir.y);
		} else {
			base = enamel * (.77 + .42*smoothstep(.18,.92,local.y));
			base *= 1.-shift*.41;
			base += (.014*fade*seed + bead*.18)*vec3(.57,.76,.97);
			// Paint accent on the coupe follows the curvature of the hood.
			if (UV2.y>.5 && local.z<-.85 && local.y>.65) {
				float line = abs(p.x-.26-.048*(local.z+1.));
				base = mix(base,vec3(.012,.018,.025),1.-smoothstep(.021,.027,line));
			}
			// Recessed panel breaks along the sill and doors.
			if (p.x>.949 && local.y>.32 && local.y<.944) {
				float gap = min(abs(local.z+.81-.22*(local.y-.5)),abs(local.z-.46-.17*(local.y-.46)));
				base *= .12+.88*smoothstep(.004,.013,gap);
			}
		}
	} else if (kind>2.5 && kind<3.5) {
		float shoulder = smoothstep(.35,.37,length(p.xy));
		float grooves = step(.022,mod(p.z,.052)) * shoulder;
		base *= 1.-.51*grooves;
		rough += .12*grooves;
	} else if (kind>3.5) {
		if (kind<4.5) {
			glow *= 2.15+3.8*signals.x+3.5*signals.z;
		} else {
			base *= .08+.92*signals.y;
			glow *= signals.y;
		}
	}
	// Soft spill on the diffuser, rear haunches and rocker panels.
	float pool = exp(-6.*abs(local.z-2.28)-5.*abs(local.y-.72));
	shine += vec3(.27,.012,.006)*pool*(.35+p.x)*(1.+1.7*signals.x);
	shine += vec3(.004,.122,.167)*exp(-14.*abs(p.x-1.055)-6.*abs(p.y-.22)-1.8*p.z);
	ALBEDO = base;
	SPECULAR = reflectivity;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = .14;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = shine + base*(glow+.038);
}

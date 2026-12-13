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

shader_type sky;
render_mode disable_fog;
uniform sampler2D sky_texture: source_color,filter_linear,repeat_enable;

// The visible sky and the reflection environment share the same horizon.
// A distant city in the radiance map breaks up low-angle chrome highlights.
vec3 skyline(vec2 uv, vec3 clouds) {
	float block = floor(uv.x*176.);
	float h = fract(sin(block*13.71)*4231.27);
	float above = .5-uv.y;
	float silhouette = smoothstep(.0,.013,.02+.127*h-above);
	vec2 cell = uv*vec2(750.,340.);
	float window = fract(sin(dot(floor(cell),vec2(15.17,51.37)))*14781.);
	float vertical = pow(max(0.,cos(uv.x*1105.84)),16.);
	vec3 neon = mix(vec3(.04,.64,1.),vec3(1.,.19,.04),step(.55,h));
	vec3 city = vec3(.014,.024,.036)+neon*(vertical*.71+smoothstep(.84,.99,window)*.82);
	return mix(clouds, city, silhouette * smoothstep(-.08,.0,above)*.87);
}

void sky() {
	vec3 ray = normalize(EYEDIR);
	float lon = atan(ray.x,-ray.z)*.15915494;
	// Compress the longitude only near the eclipse. Keep the back seam periodic.
	float u = .5 + lon * (1. + .30*(1.-smoothstep(.075,.265,abs(lon))));
	float v = .5 - asin(clamp(ray.y,-1.,1.))*.405;
	vec2 uv = vec2(u,clamp(v,.002,.998));
	vec3 clouds = texture(sky_texture,uv).rgb;
	float glow = smoothstep(.52,1.,clouds.r);
	clouds = clouds*(.87+glow*.72+pow(clouds.g,4.)*2.9) + vec3(.003,.008,.013);
	if (AT_CUBEMAP_PASS) {
		clouds = skyline(uv,clouds);
	}
	COLOR = clouds;
}

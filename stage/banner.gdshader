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

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying float crest;

void vertex() {
	float t = TIME + MODEL_MATRIX[3].x * .83 + MODEL_MATRIX[3].z * .78;
	float fold = UV.x * 19. + UV.y * 4. + sin(t*1.58 - UV.y*3.);
	crest = sin(fold)*.5+.5;
	VERTEX.z += UV.y*(.053*sin(fold) + .09*cos(t*1.16 - UV.y*4.));
	VERTEX.x += UV.y*.084*sin(t-UV.y*3.);
	VERTEX.y += UV.y*UV.y*.2 * abs(UV.x-.5);
}

void fragment() {
	float dirt = texture(grain, UV*vec2(.36,.98)).r;
	float soot = texture(grain, UV*vec2(.58,.09)).r;
	if (UV.y > .986 - pow(soot,6.)*.57 - pow(dirt,4.)*.17) { discard; }
	vec2 p = vec2(abs(UV.x - .5), (UV.y - .39)*3.6);
	float r = length(p);
	float seal = 1. - smoothstep(.014,.029,abs(r-.266));
	seal += 1. - smoothstep(.01,.02,abs(p.x-.42));
	seal += step(p.y,-.017)*step(p.x, .041)*step(-.42,p.y);
	seal += step(.3,p.y)*step(p.x,.059 - p.y*.038);
	seal += step(abs(p.x - p.y + .14),.033)*step(.2,p.y)*step(p.y,.51);
	float fabric = (.57 + dirt*.48 + soot*.26) * (.31 + .69*crest);
	ALBEDO = mix(vec3(.38,.011,.004), vec3(.91,.42,.118), min(1.,seal)*smoothstep(.16,.48,dirt))*fabric;
	EMISSION = ALBEDO*.075;
	ROUGHNESS = .89;
}

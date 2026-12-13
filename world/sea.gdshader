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
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float a = dot(pos.xz, vec2(.18,.114)) + TIME*1.37;
	float b = dot(pos.xz, vec2(.063,-.167)) + TIME*.96;
	VERTEX.y += .31*sin(a)+.26*cos(b)+.09*sin(1.61*a-b);
	pos.y = VERTEX.y;
}

void fragment() {
	vec2 coord = pos.xz*vec2(.018,.037);
	float chop = texture(grain,coord + TIME*.023).r;
	float wave = texture(grain,coord.yx*1.63-TIME*.014).r;
	float wind = texture(grain,coord*vec2(4.,7.)+vec2(TIME*.064)).r;
	float shore = max(abs(pos.x),abs(pos.z))-220.;
	float surf = 1.-smoothstep(.0,10.,shore+4.*wave);
	float foam = smoothstep(.62,.85,wind*.62+chop*.31+pos.y*.15+surf*.35);
	vec3 deep = mix(vec3(.008,.026,.052),vec3(.019,.13,.15),chop*wave+.32*surf);
	ALBEDO = mix(deep,vec3(.62,.75,.77),foam);
	METALLIC = mix(.52,.1,foam);
	ROUGHNESS = .135+.49*foam;
	NORMAL_MAP = vec3(.5+(chop-.5)*.39,.5+(wave-.5)*.42+(wind-.5)*.13,1.);
}

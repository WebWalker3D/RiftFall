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
	VERTEX.y += .22*sin(pos.x*.53+pos.z*.38+TIME*1.62)+.15*cos(pos.z*.84+TIME);
}

void fragment() {
	vec2 coord = pos.xz*vec2(.022,.036);
	float chop = texture(grain,coord + TIME*.023).r;
	float wave = texture(grain,coord*2.-TIME*.014).r;
	ALBEDO = vec3(.014,.052,.083);
	METALLIC = .62;
	ROUGHNESS = .19;
	NORMAL_MAP = vec3(.5+(chop-.5)*.37,.5+(wave-.5)*.48,1.);
}

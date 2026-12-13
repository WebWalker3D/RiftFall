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

// Smelting sluices in the arena wall feed the cooling trench below.
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	float vertical = step(.08, pos.y);
	float x = abs(pos.x) > abs(pos.z) ? pos.z : pos.x;
	vec2 uv = mix(pos.xz, vec2(x,pos.y),vertical);
	uv += mix(vec2(.0,.37),vec2(.0,1.5),vertical)*TIME;
	float coal = texture(grain,uv*vec2(.25,.053)).r;
	float flow = texture(grain,uv*vec2(.085,.032)+vec2(.002,.021)*TIME).r;
	float fleck = texture(grain,uv*.56).r;
	float heat = coal*.47 + flow*.39 + fleck*.14;
	float crust = smoothstep(.29,.50,heat);
	float flare = smoothstep(.52,.77,heat);
	float edge = abs(UV.x-.5)*2.;
	float falloff = 1. - vertical*smoothstep(.62,1.,edge)*.92;
	ALBEDO = vec3(.108,.025,.011) * (.25+coal);
	EMISSION = mix(vec3(.26,.008,.001),vec3(2.65,.17,.007),crust);
	EMISSION += vec3(4.5,2.43,.23)*flare;
	EMISSION *= falloff * (.56 + .52*fleck);
	ROUGHNESS = .48;
}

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
#include "res://actors/enamel.gdshaderinc"

instance uniform float scorch = 0.0;
instance uniform float surge = 0.0;

void vertex() {
	local = VERTEX;
	planes = abs(NORMAL);
}

void fragment() {
	vec4 plate = enamel(COLOR.rgb, .9, UV.x, NORMAL, VERTEX);
	float pulse = .16 * sin(3.2 * TIME + local.y * 6.);
	ALBEDO = plate.rgb;
	ROUGHNESS = plate.a;
	METALLIC = mix(.48, .76, step(COLOR.r, COLOR.b));
	RIM = .45;
	RIM_TINT = .22;
	EMISSION = COLOR.rgb * COLOR.a * (2.55 + pulse + surge * 5.) + vec3(1., .47, .14) * scorch;
}

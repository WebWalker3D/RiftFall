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

instance uniform float scorch = 0.0;
instance uniform float surge = 0.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	// Fine cast-iron grain and occasional pale scratches across the paint.
	vec3 p = fract(floor(local * 211.0) * vec3(0.1031,0.1030,0.0973));
	p += dot(p, p.yzx + 33.33);
	float grain = fract((p.x + p.y) * p.z);
	float nick = step(0.993,grain) * 0.092;
	ALBEDO = COLOR.rgb * (0.78 + 0.29 * grain) + vec3(nick);
	ROUGHNESS = 0.34 + 0.16 * grain;
	METALLIC = 0.47;
	RIM = 0.32;
	RIM_TINT = 0.42;
	EMISSION = COLOR.rgb * (0.12 + COLOR.a * (2.9 + surge * 4.0)) + vec3(1.0,0.47,0.14) * scorch;
}

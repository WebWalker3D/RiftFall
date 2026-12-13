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

uniform vec3 flux : source_color;
uniform float impulse;

void vertex() {
	local = VERTEX;
	planes = abs(NORMAL);
	// Preserve world lighting but compress depth to avoid clipping.
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	POSITION.z = mix(POSITION.z, POSITION.w, .91);
}

void fragment() {
	vec4 plate = enamel(COLOR.rgb, 5.8, UV.x, NORMAL, VERTEX);
	float current = .5 + .5 * sin(8. * TIME - 53. * local.z);
	ALBEDO = mix(plate.rgb, flux * .3, COLOR.a);
	ROUGHNESS = plate.a - .08;
	METALLIC = mix(.48, .72, step(COLOR.r, COLOR.b));
	float fringe = pow(1. - max(0., dot(NORMAL, VIEW)), 3.);
	vec3 reflected = mix(vec3(.055, .087, .12), flux * .35, clamp(.5 - local.z, 0., 1.));
	EMISSION = flux * COLOR.a * (2.68 + current * 1.43 + impulse * 4.) + reflected * fringe * 1.4;
}

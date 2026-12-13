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

uniform sampler2D cladding : source_color, repeat_enable, filter_linear_mipmap;
uniform bool spire = false;
varying vec3 world;
varying vec3 axis;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	axis = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
}

void fragment() {
	vec2 p = axis.y > .8 ? world.xz : vec2(axis.x > axis.z ? world.z : world.x,-world.y);
	vec3 plates = texture(cladding,p*vec2(.17,.13)).rgb;
	vec2 tile = abs(fract(p*vec2(1.25,.51))-.5);
	float slit = (1.-smoothstep(.055,.17,tile.x)) * (1.-smoothstep(.13,.19,tile.y));
	float light = fract(dot(floor(p*vec2(1.25,.51)),vec2(.45327,.27485)));
	float wythe = 1.-smoothstep(.017,.093,abs(tile.x-.43));
	ALBEDO = (plates*.44 + vec3(.004,.008,.011))*(1.-wythe*.67);
	ROUGHNESS = .49 + plates.r*.52;
	METALLIC = .51;
	if (!spire) {
		EMISSION = vec3(2.12,.31,.032)*slit*smoothstep(.75,1.,light);
	}
}

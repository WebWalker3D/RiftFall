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

uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying vec3 planes;

// Mipmapped, object-locked wear. UV.x marks the narrow rims of each
// armoured shell, so chips expose the most metal near the rolled edges.
vec4 enamel(vec3 pigment, float scale, float edge, inout vec3 normal, vec3 pos) {
	vec3 v = local * scale;
	vec2 p = planes.y > .59 ? v.xz : (planes.x > .59 ? v.zy : v.xy);
	float stain = texture(patina, p * .3).r;
	float flake = texture(patina, p * 2.9).r;
	float grit = texture(patina, p * 12.).r;
	float brushed = texture(patina, mat2(vec2(16., .27), vec2(-6., .8)) * p).r;
	float gouge = smoothstep(.71, .79, brushed) * smoothstep(.48, .67, flake);
	float chips = smoothstep(.665, .764, .54 * grit + .46 * flake + edge * .17);
	float wear = max(gouge, chips);
	float sheen = .64 * stain + .36 * brushed;
	vec3 base = pigment * (.32 + sheen * .85 + .32 * grit + .37 * flake);
	base = mix(base, vec3(.39, .36, .31), wear);
	float rough = clamp(.24 + .31 * sheen - .18 * wear + .21 * (flake - .5), .16, .65);

	// Surface gradient perturbation on irregular facets without stored tangents.
	vec3 u = dFdx(pos), w = dFdy(pos);
	vec3 axis = cross(w, normal), ortho = cross(normal, u);
	float det = dot(u, axis);
	float height = (.00045 * (grit + flake) - .00035 * wear) / scale;
	vec3 offset = dFdx(height) * axis + dFdy(height) * ortho;
	normal = normalize(normal - offset * sign(det) / max(abs(det), 1e-9));
	return vec4(base, rough);
}

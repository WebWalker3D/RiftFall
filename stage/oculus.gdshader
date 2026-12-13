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

render_mode unshaded;

// A stained-glass rose set in cast iron. The aperture turns slowly behind
// fixed ribs, with a different colour for each pair of opposing galleries.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 glass : source_color = vec3(1.,.38,.09);

float bar(float d, float width, float aa) {
	return 1. - smoothstep(width,width + aa,abs(d));
}

void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p);
	float a = atan(p.y,p.x);
	float aa = clamp(fwidth(r),.007,.07);
	float dirt = texture(grain, UV*.674).r;
	float glasswork = .5 + .5*cos(a*12.-TIME*.55);
	float petals = abs(fract(a*1.27324+.5)-.5);
	float lobe = length(vec2((r-.556)*.86, petals*.493));
	float spokes = bar(.5-petals,.054,aa) * step(.25,r);
	float rings = bar(r-.304,.026,aa) + bar(r-.78,.017,aa);
	rings += bar(r-.91,.04,aa) + bar(r-.16,.02,aa);
	float bars = clamp(spokes + rings + bar(lobe-.184,.014,aa),0.,1.);
	float source = bar(lobe,.164,aa)*.92 + bar(r-.22,.05,aa)*1.3;
	source += bar(r-.85,.03,aa) + bar(r,.085,aa)*2.;
	source += .25*bar(r,.78,aa);
	vec3 fill = vec3(.008,.012,.018)*(.48+dirt);
	vec3 rim = glass*source*mix(1.,.023,bars)*(.86 + glasswork)*(.37 + dirt*1.8);
	ALBEDO = fill + rim;
}

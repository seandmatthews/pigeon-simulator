class_name AmesMaterials
extends RefCounted
## The town's shared materials. Every baked or authored colour in the Ames
## world is a normal sRGB hex value; hand it to a mesh or instance exactly as
## authored and never convert it first. The desktop renderer (Forward+) works
## in linear light and the web's (Compatibility) works on the authored values
## directly, so `authored()` below converts for the first and leaves the second
## alone. A conversion done in GDScript is wrong in one of the two.
##
## - `matte()` — boxes, gables, props: the colour, lit, nothing else.
## - `facade()` — building massing: the same, plus windows, storeys, trim and
##   a roof, drawn in real metres from the instance's own size.
## - `ground()` / `plate()` / `water()` — the flat layers. They are stacked
##   centimetres apart, which a depth buffer cannot tell apart from a few
##   hundred metres up, so they also carry the height bias (`GROUND_BIAS`).
## - `foliage()` — tree crowns, with the wind sway.

## An authored colour in the renderer's own space. `is_srgb` is the shader
## built-in OUTPUT_IS_SRGB, which a function cannot read for itself.
const AUTHORED := "
vec3 authored(vec3 c, bool is_srgb) {
	if (is_srgb) {
		return c;
	}
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
"

## Pushes a flat layer back in depth by how LOW it lies in the stack, so even
## thin stacking wins by many integer depth steps on WebGL2's 24-bit depth
## buffer however far away the camera is. It cannot hide anything: whatever
## stands on the ground is above y 0, and a ray that reached the ground cannot
## meet it again further on. With near 0.25 (T-342) the lowest layer is cut off
## past 1,497 m on phones and 2,204 m on desktop, well behind the haze.
const GROUND_BIAS := "
const float STACK_TOP = 0.14; // The highest flat (tie stripes), metres.
const float BIAS_PER_METRE = 6.0e-4;
// `is_gl` is OUTPUT_IS_SRGB: the web renderer's depth runs over twice the range.
vec4 stacked(mat4 projection, vec4 view_pos, float world_y, bool is_gl) {
	vec4 clip = projection * view_pos;
	clip.z -= clamp(STACK_TOP - world_y, 0.0, STACK_TOP) * BIAS_PER_METRE * (is_gl ? 1.0 : 0.5) * clip.w;
	return clip;
}
"

const MATTE_CODE := "
shader_type spatial;
" + AUTHORED + "
void vertex() {
	COLOR.rgb = authored(COLOR.rgb, OUTPUT_IS_SRGB);
	vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * (MODEL_MATRIX * vec4(VERTEX, 1.0)));
	// (T-343) Cornice/parapet slabs sit flush or 2 cm under flat roofs; push
	// only their horizontal top face back in reverse-Z depth (flagged via
	// COLOR.a < 0.5: 0.0 DowntownFabric, 0.25 baked Dress) so they never poke
	// through roofs on 24-bit WebGL2 while vertical bands stay exact.
	if (COLOR.a < 0.5 && NORMAL.y > 0.5) {
		float bias = COLOR.a < 0.125 ? 6.0e-6 : 8.0e-6;
		clip.z -= bias * (OUTPUT_IS_SRGB ? 1.0 : 0.5) * clip.w;
	}
	POSITION = clip;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.2;
}
"

const GROUND_CODE := "
shader_type spatial;
render_mode cull_disabled;
uniform float roughness = 1.0;
uniform float specular = 0.0;
" + AUTHORED + GROUND_BIAS + "
void vertex() {
	COLOR.rgb = authored(COLOR.rgb, OUTPUT_IS_SRGB);
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	POSITION = stacked(PROJECTION_MATRIX, VIEW_MATRIX * world, world.y, OUTPUT_IS_SRGB);
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = roughness;
	SPECULAR = specular;
}
"

## The plate runs under the whole town and out into the haze. It stays unshaded:
## one flat colour from any view (a lit plate whitens towards the horizon).
const PLATE_CODE := "
shader_type spatial;
render_mode unshaded;
uniform vec3 color : source_color;
" + GROUND_BIAS + "
void vertex() {
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	POSITION = stacked(PROJECTION_MATRIX, VIEW_MATRIX * world, world.y, OUTPUT_IS_SRGB);
}
void fragment() {
	ALBEDO = color;
}
"

## Window styles, the `INSTANCE_CUSTOM.y` codes. The names are the ones the
## building facts table and the bake use.
const STYLES: Dictionary = {
	"none": 0, "punched": 1, "ribbon": 2, "curtain": 3, "arched": 4,
	"storefront": 5, "few": 6, "house": 7,
}

## Trim (window surrounds, base course, coping) and flat-roof colours. An
## instance names one of each by index; a sourced hex snaps to the nearest.
const TRIMS: Array[Color] = [
	Color("#E9E2D0"), ## Limestone.
	Color("#F6F3EA"), ## White paint.
	Color("#CFC4AE"), ## Buff stone.
	Color("#B9B4A8"), ## Concrete.
	Color("#7C4A38"), ## Dark brick.
	Color("#5C6468"), ## Dark metal.
	Color("#8FA08C"), ## Aged copper.
	Color("#D9A441"), ## Gold.
]
const ROOFS: Array[Color] = [
	Color("#CFC8B8"), ## Tan ballast.
	Color("#E4E1D8"), ## White membrane.
	Color("#A9A79F"), ## Grey gravel.
	Color("#77756F"), ## Dark membrane.
	Color("#B4694A"), ## Clay tile.
	Color("#7FA58F"), ## Copper green.
	Color("#8DA662"), ## Planted roof.
	Color("#6C7480"), ## Slate.
]

const FACADE_CODE := "
shader_type spatial;

// Everything here is mixed as authored sRGB; ALBEDO converts once, at the end.
uniform vec3 trims[8];
uniform vec3 roofs[8];

varying flat vec3 wall_color;
varying flat vec3 trim_color;
varying flat vec3 roof_color;
varying flat vec2 face_size; // Metres: width and height of this face.
varying flat float storey;
varying flat float style;
varying flat float seed;
varying flat float is_roof;
varying vec2 at; // Metres from the face's bottom corner.
" + AUTHORED + "
float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Coverage of a centred span of half-width `half_w`, repeated every `period`,
// at distance `d` from its middle: crisp up close, its own average once the
// pattern is smaller than a pixel, so far facades neither shimmer nor vanish.
float span(float d, float half_w, float period, float px) {
	float crisp = 1.0 - smoothstep(half_w - px * 0.5, half_w + px * 0.5, abs(d));
	return mix(crisp, min(2.0 * half_w / period, 1.0), smoothstep(0.35, 0.9, px / period));
}

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz),
			length(MODEL_MATRIX[2].xyz));
	vec3 m = (VERTEX + 0.5) * size;
	is_roof = step(0.5, abs(NORMAL.y));
	if (is_roof > 0.5) {
		at = m.xz;
		face_size = size.xz;
	} else if (abs(NORMAL.x) > 0.5) {
		at = m.zy;
		face_size = size.zy;
	} else {
		at = m.xy;
		face_size = size.xy;
	}
	storey = INSTANCE_CUSTOM.x;
	style = INSTANCE_CUSTOM.y;
	int pair = int(INSTANCE_CUSTOM.z + 0.5);
	trim_color = trims[pair / 8];
	roof_color = roofs[pair - (pair / 8) * 8];
	seed = INSTANCE_CUSTOM.w;
	wall_color = COLOR.rgb * (0.97 + 0.06 * seed);
	vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * (MODEL_MATRIX * vec4(VERTEX, 1.0)));
	// (T-343) Deterministic per-building/wing roof depth separation in reverse-Z
	// so overlapping same-height wings never Z-fight while beating cornices.
	if (is_roof > 0.5) {
		clip.z -= (0.2 + 0.8 * seed) * 3.0e-6 * (OUTPUT_IS_SRGB ? 1.0 : 0.5) * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	vec2 px = max(fwidth(at), vec2(0.001));
	vec3 color = wall_color;
	float gloss = 0.0;
	if (is_roof > 0.5) {
		// A coping round the edge and a faint seam grid, so a flat roof has scale.
		vec2 edge = min(at, face_size - at);
		float rim = 1.0 - smoothstep(0.5 - px.x, 0.5 + px.x, min(edge.x, edge.y));
		if (px.x < 0.8) {
			vec2 grid = abs(fract(at / 6.0) - 0.5) * 6.0;
			float seam = max(1.0 - smoothstep(0.06, 0.06 + px.x, 3.0 - grid.x),
					1.0 - smoothstep(0.06, 0.06 + px.y, 3.0 - grid.y));
			seam *= 1.0 - smoothstep(0.2, 0.8, px.x);
			color = mix(roof_color * (1.0 - 0.12 * seam), trim_color, rim * 0.8);
		} else {
			color = mix(roof_color, trim_color, rim * 0.8);
		}
	} else {
		float w = face_size.x;
		float h = face_size.y;
		bool house = style > 6.5;
		bool few = style > 5.5 && !house;
		bool shop = style > 4.5 && style < 5.5;
		bool arched = style > 3.5 && style < 4.5;
		bool curtain = style > 2.5 && style < 3.5;
		bool ribbon = style > 1.5 && style < 2.5;

		float bay = house ? 3.4 : (few ? 9.0 : (curtain ? 2.4 : (ribbon ? 4.8 : 3.6)));
		float bays = max(1.0, floor((w - 0.6) / bay));
		float pitch = w / bays;
		vec2 half_win = house ? vec2(0.55, 0.72) : vec2(0.8, min(1.0, storey * 0.27));
		float mid = storey * 0.54;
		if (ribbon) {
			half_win = vec2(pitch * 0.47, storey * 0.23);
		} else if (curtain) {
			half_win = vec2(pitch * 0.46, storey * 0.44);
			mid = storey * 0.5;
		} else if (few) {
			half_win = vec2(1.4, 0.55);
			mid = storey * 0.72;
		}
		float fits_base = step(0.5, style) * step(1.8, w);
		float frame_w = house ? 0.14 : 0.2;
		// (T-331) Far early-out: once a single pixel spans more than a full bay
		// and storey (px >= 0.9 * period and near == 0), span() has converged to
		// its exact analytical area average — skip per-pane hash21, arched sqrt,
		// lap siding, mullions, storefront awnings and front doors.
		if (px.x >= pitch * 0.9 && px.y >= storey * 0.9) {
			float glass = min(2.0 * half_win.x / pitch, 1.0)
					* min(2.0 * half_win.y / storey, 1.0) * fits_base;
			float frame = curtain ? 0.0
					: min(2.0 * (half_win.x + frame_w) / pitch, 1.0)
					* min(2.0 * (half_win.y + frame_w) / storey, 1.0) * fits_base;
			if (!house) {
				float base = 1.0 - smoothstep(0.7, 0.7 + px.y, at.y);
				float coping = smoothstep(h - 0.75, h - 0.75 + px.y, at.y);
				color = mix(color, trim_color, max(base * 0.55, coping * 0.9));
			}
			color = mix(color, trim_color, frame);
			color = mix(color, vec3(0.34, 0.455, 0.54), glass);
			gloss = glass;
		} else {
			float level = floor(at.y / storey);
			float column = floor(at.x / pitch);
			float dx = at.x - (column + 0.5) * pitch;
			float sill = at.y - level * storey;
			float dy = sill - mid;
			float top = half_win.y;
			if (arched) {
				// The head of the window curves down toward its jambs.
				top += half_win.x * 0.7 * (sqrt(max(0.0, 1.0 - dx * dx / (half_win.x * half_win.x))) - 0.4);
			}
			float win_y = dy > 0.0 ? dy * half_win.y / top : dy;
			// Whole storeys only, and no glass where the wall is too short for it.
			float fits = step((level + 1.0) * storey, h + 0.25) * fits_base;
			float glass = span(dx, half_win.x, pitch, px.x) * span(win_y, half_win.y, storey, px.y) * fits;
			float frame = curtain ? 0.0 : span(dx, half_win.x + frame_w, pitch, px.x)
					* span(win_y, half_win.y + frame_w, storey, px.y) * fits;
			float near = 1.0 - smoothstep(0.08, 0.35, px.x);

			float pane = hash21(vec2(column, level) + seed * 91.7);
			vec3 pane_color = mix(vec3(0.24, 0.33, 0.41), vec3(0.44, 0.58, 0.67), pane);
			if (near > 0.001) {
				pane_color = mix(pane_color, vec3(0.81, 0.71, 0.53), step(0.93, pane) * near);
				if (house || arched) {
					float bar = (1.0 - smoothstep(0.03, 0.03 + px.x, abs(dx))) * near;
					pane_color = mix(pane_color, trim_color, bar);
				}
			}

			if (house) {
				if (near > 0.001) {
					// Lap siding: a soft shadow line every 30 cm.
					color *= 1.0 - 0.07 * near * smoothstep(0.75, 1.0, fract(at.y / 0.3));
				}
			} else {
				// Base course and coping.
				float base = 1.0 - smoothstep(0.7, 0.7 + px.y, at.y);
				float coping = smoothstep(h - 0.75, h - 0.75 + px.y, at.y);
				color = mix(color, trim_color, max(base * 0.55, coping * 0.9));
			}
			color = mix(color, trim_color, frame);
			color = mix(color, pane_color, glass);
			gloss = glass;

			if (shop && level < 0.5 && w > 3.0) {
				// Street level: glass between piers, a sign band, a striped awning.
				float front = floor(w / 7.0 + 0.5);
				front = max(front, 1.0);
				float front_w = w / front;
				float unit = floor(at.x / front_w);
				float fx = at.x - (unit + 0.5) * front_w;
				float open = span(fx, front_w * 0.5 - 0.45, front_w, px.x);
				float show = open * step(0.6, at.y) * step(at.y, 2.7);
				float pick = hash21(vec2(unit, seed * 57.0));
				vec3 awning = pick < 0.25 ? vec3(0.70, 0.23, 0.25)
						: (pick < 0.5 ? vec3(0.22, 0.48, 0.38)
						: (pick < 0.75 ? vec3(0.25, 0.40, 0.60) : vec3(0.84, 0.62, 0.22)));
				if (near > 0.001) {
					float stripe = step(0.5, fract(at.x / 0.9));
					awning = mix(awning, vec3(0.94, 0.92, 0.87), stripe * near);
				}
				color = mix(color, trim_color * 0.9, step(at.y, storey));
				color = mix(color, vec3(0.29, 0.38, 0.44) + 0.12 * pick, show);
				color = mix(color, awning, open * step(2.7, at.y) * step(at.y, 3.35));
				gloss = max(gloss * step(storey, at.y), show);
			} else if (house && level < 0.5 && near > 0.001) {
				// One front door, on a face picked by the seed.
				float door_x = w * (0.3 + 0.4 * seed);
				float door = (1.0 - smoothstep(0.5, 0.5 + px.x, abs(at.x - door_x)))
						* step(at.y, 2.1) * step(4.0, w);
				vec3 paint = seed < 0.33 ? vec3(0.70, 0.25, 0.22)
						: (seed < 0.66 ? vec3(0.25, 0.44, 0.57) : vec3(0.31, 0.54, 0.41));
				color = mix(color, paint, door * near);
			}
		}
	}
	ALBEDO = authored(color, OUTPUT_IS_SRGB);
	ROUGHNESS = mix(1.0, 0.35, gloss);
	SPECULAR = mix(0.1, 0.5, gloss);
}
"

## (T-331) Streamlined mobile facade shader: preserves building windows, glass
## specular, trim frames, storefronts and roof rims while dropping fine
## micro-detail (arched sqrt, mullion bars, lap siding, roof seam grid, front
## doors, awning stripes) to cut fragment ALU and register pressure on mobile
## WebGL2 tile GPUs.
const FACADE_MOBILE_CODE := "
shader_type spatial;

uniform vec3 trims[8];
uniform vec3 roofs[8];

varying flat vec3 wall_color;
varying flat vec3 trim_color;
varying flat vec3 roof_color;
varying flat vec2 face_size;
varying flat float storey;
varying flat float style;
varying flat float seed;
varying flat float is_roof;
varying vec2 at;
" + AUTHORED + "
float span(float d, float half_w, float period, float px) {
	float crisp = 1.0 - smoothstep(half_w - px * 0.5, half_w + px * 0.5, abs(d));
	return mix(crisp, min(2.0 * half_w / period, 1.0), smoothstep(0.35, 0.9, px / period));
}

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz),
			length(MODEL_MATRIX[2].xyz));
	vec3 m = (VERTEX + 0.5) * size;
	is_roof = step(0.5, abs(NORMAL.y));
	if (is_roof > 0.5) {
		at = m.xz;
		face_size = size.xz;
	} else if (abs(NORMAL.x) > 0.5) {
		at = m.zy;
		face_size = size.zy;
	} else {
		at = m.xy;
		face_size = size.xy;
	}
	storey = INSTANCE_CUSTOM.x;
	style = INSTANCE_CUSTOM.y;
	int pair = int(INSTANCE_CUSTOM.z + 0.5);
	trim_color = trims[pair / 8];
	roof_color = roofs[pair - (pair / 8) * 8];
	seed = INSTANCE_CUSTOM.w;
	wall_color = COLOR.rgb * (0.97 + 0.06 * seed);
	vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * (MODEL_MATRIX * vec4(VERTEX, 1.0)));
	// (T-343) Deterministic per-building/wing roof depth separation in reverse-Z
	// so overlapping same-height wings never Z-fight while beating cornices.
	if (is_roof > 0.5) {
		clip.z -= (0.2 + 0.8 * seed) * 3.0e-6 * (OUTPUT_IS_SRGB ? 1.0 : 0.5) * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	vec2 px = max(fwidth(at), vec2(0.001));
	vec3 color = wall_color;
	float gloss = 0.0;
	if (is_roof > 0.5) {
		vec2 edge = min(at, face_size - at);
		float rim = 1.0 - smoothstep(0.5 - px.x, 0.5 + px.x, min(edge.x, edge.y));
		color = mix(roof_color, trim_color, rim * 0.8);
	} else {
		float w = face_size.x;
		float h = face_size.y;
		bool house = style > 6.5;
		bool few = style > 5.5 && !house;
		bool shop = style > 4.5 && style < 5.5;
		bool curtain = style > 2.5 && style < 3.5;
		bool ribbon = style > 1.5 && style < 2.5;

		float bay = house ? 3.4 : (few ? 9.0 : (curtain ? 2.4 : (ribbon ? 4.8 : 3.6)));
		float bays = max(1.0, floor((w - 0.6) / bay));
		float pitch = w / bays;
		vec2 half_win = house ? vec2(0.55, 0.72) : vec2(0.8, min(1.0, storey * 0.27));
		float mid = storey * 0.54;
		if (ribbon) {
			half_win = vec2(pitch * 0.47, storey * 0.23);
		} else if (curtain) {
			half_win = vec2(pitch * 0.46, storey * 0.44);
			mid = storey * 0.5;
		} else if (few) {
			half_win = vec2(1.4, 0.55);
			mid = storey * 0.72;
		}
		float fits_base = step(0.5, style) * step(1.8, w);
		float frame_w = house ? 0.14 : 0.2;
		if (px.x >= pitch * 0.9 && px.y >= storey * 0.9) {
			float glass = min(2.0 * half_win.x / pitch, 1.0)
					* min(2.0 * half_win.y / storey, 1.0) * fits_base;
			float frame = curtain ? 0.0
					: min(2.0 * (half_win.x + frame_w) / pitch, 1.0)
					* min(2.0 * (half_win.y + frame_w) / storey, 1.0) * fits_base;
			color = mix(color, trim_color, frame);
			color = mix(color, vec3(0.34, 0.455, 0.54), glass);
			gloss = glass;
		} else {
			float level = floor(at.y / storey);
			float column = floor(at.x / pitch);
			float dx = at.x - (column + 0.5) * pitch;
			float dy = (at.y - level * storey) - mid;
			float fits = step((level + 1.0) * storey, h + 0.25) * fits_base;
			float glass = span(dx, half_win.x, pitch, px.x) * span(dy, half_win.y, storey, px.y) * fits;
			float frame = curtain ? 0.0 : span(dx, half_win.x + frame_w, pitch, px.x)
					* span(dy, half_win.y + frame_w, storey, px.y) * fits;
			if (!house) {
				float base = 1.0 - smoothstep(0.7, 0.7 + px.y, at.y);
				float coping = smoothstep(h - 0.75, h - 0.75 + px.y, at.y);
				color = mix(color, trim_color, max(base * 0.55, coping * 0.9));
			}
			color = mix(color, trim_color, frame);
			color = mix(color, mix(vec3(0.28, 0.38, 0.46), vec3(0.42, 0.55, 0.64), fract(seed * 7.3 + column * 0.37)), glass);
			gloss = glass;
			if (shop && level < 0.5 && w > 3.0) {
				float front = max(1.0, floor(w / 7.0 + 0.5));
				float front_w = w / front;
				float fx = at.x - (floor(at.x / front_w) + 0.5) * front_w;
				float open = span(fx, front_w * 0.5 - 0.45, front_w, px.x);
				float show = open * step(0.6, at.y) * step(at.y, 2.7);
				color = mix(color, trim_color * 0.9, step(at.y, storey));
				color = mix(color, vec3(0.35, 0.44, 0.50), show);
				gloss = max(gloss * step(storey, at.y), show);
			}
		}
	}
	ALBEDO = authored(color, OUTPUT_IS_SRGB);
	ROUGHNESS = mix(1.0, 0.35, gloss);
	SPECULAR = mix(0.1, 0.5, gloss);
}
"

const FOLIAGE_CODE := "
shader_type spatial;

uniform float sway_amp = 0.16;
uniform float sway_speed = 1.2;
uniform vec2 sway_dir = vec2(0.82, 0.57);
" + AUTHORED + "
// COLOR.a weights the sway (trunk 0, crown top 1) and the phase comes from the
// instance origin, so trees sway off-beat with no per-instance data.
void vertex() {
	float weight = COLOR.a;
	COLOR.rgb = authored(COLOR.rgb, OUTPUT_IS_SRGB);
	if (sway_amp > 0.0 && weight > 0.001) {
		vec2 org = MODEL_MATRIX[3].xz;
		float phase = org.x * 0.053 + org.y * 0.041;
		float wind = sin(TIME * sway_speed + phase)
				+ 0.4 * sin(TIME * sway_speed * 2.63 + phase * 1.71 + 1.3);
		VERTEX.xz += sway_dir * (wind * sway_amp * weight);
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
"

## (T-331) Static mobile foliage shader: compiles out TIME/sin() vertex math
## completely when sway is off instead of branching on sway_amp at runtime.
const FOLIAGE_STILL_CODE := "
shader_type spatial;
" + AUTHORED + "
void vertex() {
	COLOR.rgb = authored(COLOR.rgb, OUTPUT_IS_SRGB);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
"

static var _cache: Dictionary = {}


static func matte() -> ShaderMaterial:
	return _shared("matte", MATTE_CODE)


## The matte shader without back-face culling, for lofts and caps that are
## read from both sides.
static func matte_two_sided() -> ShaderMaterial:
	return _shared("matte_two_sided", MATTE_CODE.replace(
			"shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;"))


static func facade() -> ShaderMaterial:
	return facade_for(Game.is_mobile())


static func facade_for(mobile: bool) -> ShaderMaterial:
	var key := "facade_mobile" if mobile else "facade"
	var code := FACADE_MOBILE_CODE if mobile else FACADE_CODE
	var mat := _shared(key, code)
	if mat.get_shader_parameter("trims") == null:
		mat.set_shader_parameter("trims", _raw(TRIMS))
		mat.set_shader_parameter("roofs", _raw(ROOFS))
	return mat


static func ground() -> ShaderMaterial:
	return _shared("ground", GROUND_CODE)


## The kit-built landmarks' own: matte, one-sided, and with the ground bias, so a
## landmark's plaza or pond can sit in the same mesh as its walls.
static func landmark() -> ShaderMaterial:
	var mat := _shared("landmark", GROUND_CODE.replace("render_mode cull_disabled;\n", ""))
	mat.set_shader_parameter("specular", 0.2)
	return mat


## (T-331) Shares GROUND_CODE's compiled Shader resource (distinct material
## uniforms, zero duplicate WebGL2 shader compilation).
static func water(roughness: float) -> ShaderMaterial:
	var key := "water_%.3f" % roughness
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = ground().shader
	mat.set_shader_parameter("roughness", roughness)
	mat.set_shader_parameter("specular", 0.5)
	_cache[key] = mat
	return mat


static func plate(color: Color) -> ShaderMaterial:
	var mat := _shared("plate", PLATE_CODE)
	mat.set_shader_parameter("color", color)
	return mat


## `sway` off freezes the crowns with a sway-free vertex shader (T-331): phones
## skip compiling and executing the per-vertex TIME trigonometry.
static func foliage(sway: bool) -> ShaderMaterial:
	if not sway:
		return _shared("foliage_still", FOLIAGE_STILL_CODE)
	return _shared("foliage", FOLIAGE_CODE)


## One building's `INSTANCE_CUSTOM` for `facade()`: storey height, window
## style, the trim/roof pair and a 0..1 seed. Reads the bake's own facts when
## the entry carries them (`st` storeys, `w` window style, `t` trim, `rc` roof
## colour) and falls back to the look of its district.
static func facade_custom(entry: Dictionary, height: float) -> Color:
	var id := str(entry.get("id", ""))
	var roll := absi(id.hash())
	var variety := float(roll % 997) / 997.0
	var district := str(entry.get("d", "residential"))
	var gabled := str(entry.get("v", "")).begins_with("gable")
	var storeys := int(entry.get("st", 0))
	if storeys <= 0:
		storeys = maxi(1, roundi(height / (3.0 if gabled else 3.9)))
	var style := str(entry.get("w", ""))
	if not STYLES.has(style):
		style = _district_style(district, gabled, storeys, entry)
	var trim: int = _nearest(TRIMS, entry["t"]) if entry.has("t") \
			else (1 if gabled or style == "house" else [0, 0, 2, 3][roll % 4])
	## Downtown's old blocks have tarred roofs, with a pale one here and there.
	var roof: int = _nearest(ROOFS, entry["rc"]) if entry.has("rc") \
			else ([3, 3, 2, 3, 1][(roll / 7) % 5] if district == "downtown"
			else [0, 1, 2, 0][(roll / 7) % 4])
	return Color(height / float(storeys), float(STYLES[style]),
			float(trim * 8 + roof), variety)


## The same four numbers for a wall that states its look outright.
static func facade_facts(height: float, storeys: int, style: String, trim: Color,
		roof: Color, variety: float) -> Color:
	assert(STYLES.has(style), "no facade style named %s" % style)
	return Color(height / float(maxi(storeys, 1)), float(STYLES.get(style, 0)),
			float(_nearest(TRIMS, [trim.r, trim.g, trim.b]) * 8
					+ _nearest(ROOFS, [roof.r, roof.g, roof.b])), variety)


static func _district_style(district: String, gabled: bool, storeys: int,
		entry: Dictionary) -> String:
	if gabled:
		return "house"
	var size: Array = entry.get("s", [10.0, 10.0, 10.0])
	var big := float(size[0]) * float(size[2]) > 1500.0
	match district:
		"downtown", "campustown":
			return "storefront"
		"campus":
			return "punched"
		"lincolnway":
			return "few" if storeys <= 1 and big else "storefront"
	return "few" if storeys <= 1 and big else "punched"


## Colours as plain vectors, so no renderer converts them on the way in.
static func _raw(palette: Array[Color]) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: Color in palette:
		out.append(Vector3(c.r, c.g, c.b))
	return out


## The palette entry that looks most like `rgb`. Hue counts three times as much as
## brightness: by plain distance a mid grey is nearest to copper green.
static func _nearest(palette: Array[Color], rgb: Array) -> int:
	var want := Vector3(rgb[0], rgb[1], rgb[2])
	var want_grey := (want.x + want.y + want.z) / 3.0
	var best := 0
	var best_d := INF
	for i: int in palette.size():
		var have := Vector3(palette[i].r, palette[i].g, palette[i].b)
		var grey := (have.x + have.y + have.z) / 3.0
		var hue := (have - Vector3.ONE * grey) - (want - Vector3.ONE * want_grey)
		var d := (grey - want_grey) * (grey - want_grey) + 9.0 * hue.length_squared()
		if d < best_d:
			best_d = d
			best = i
	return best


static func _shared(key: String, code: String) -> ShaderMaterial:
	if _cache.has(key):
		return _cache[key]
	var shader := Shader.new()
	shader.code = code
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_cache[key] = mat
	return mat

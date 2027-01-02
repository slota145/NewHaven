// People (PersonMeshes): meshes for everyone in MultiMeshes. Clothes, hair and the movement come from the instance's data,
// so there are no skeletons (docs/ARCHITECTURE.md, section 5). Joints: hips, waist, neck, shoulders, elbows and knees.
// UV.x = where the colour comes from (0 COLOR itself, 1 shirt, 2 trousers or skirt, 3 skin, 4 hair, 5 white of an eye, 6 eye, 7 shoe, 8 shaft of a boot, 9 winter coat;
//   those are multiplied by COLOR)
// UV.y = the bone (0 torso, 1 head, 2/3 upper arms, 4/5 forearms, 6/7 thighs, 8/9 shins, 10 skirt, 11 tool, 12 saw, 14 arrow); odd = the right one
// INSTANCE_CUSTOM = (shirt colour, trousers colour + 16 × skin + 64 when the shoes are worn out, hair colour + 8 × size of the head (0..15) + 128 × bent with age, pose);
//   pose: 0 standing, 1..2 = walking at that phase, 3..4 = chopping, 5..6 = sawing (with the saw), 7..8 = sawing
//   (the other end), 9..10 = busy at a bench, 11 = sitting, 13..14 = hoeing, 15..16 = walking with a load in the arms,
//   17..18 = waving, 19..20 = rowing, 21..22 = bending down to something ahead, up, and down again, 23 = lying,
//   24..25 = felling a tree with sideways strokes, 26..27 = kneading, 28..29 = holding a long shovel (.0) and reaching out with it,
//   30..31 = mowing with a scythe, 32..33 = walking and sowing, 34..35 = a pickaxe against a wall, 36..37 = levering with a
//   crowbar, 38..39 = hammer and chisel ... 56..57 = sneaking, 58..59 = with the bow on one knee, 60..61 = busy on both knees,
//   62..63 = with the bow, standing, 64..65 = picking from a bush, 66..67 = reaching up,
//   68..69 = dancing in a ring, 70..71 = clapping, 72..73 = the fiddle, 74..75 = the flute, 76..77 = at a table with a mug, 78..79 = a drum,
//   80..105 = gestures (Idling), 108..109 = scraping a hide, 110..111 = sitting, with a small hammer, 112..113 = sitting, pulling a thread,
//   114..115 = sitting, holding something up to look at it, 116..117 = trying on new shoes, 118..119 = as 52, with a paddle,
//   120..125 = on a table with the legs crossed: sewing, biting off the thread, holding up a coat, 126..127 = cutting with shears,
//   128..129 = blowing into cold hands, 130..131 = shivering, 132..133 = stamping, 134..135 = at a fire, 136..137 = putting on a coat,
//   138..139 = planting on both knees, 140..141 = with a watering can, 142..143 = pulling up a vegetable,
//   144..145 = the same with a fall and a very small carrot, 146..147 = turning grain with a shovel, 148..149 = drawing a rope down,
//   168..169 = looking through a spyglass, 170..171 = on stilts, tying something overhead, 172..173 = walking on stilts,
//   174..175 = with shears at a branch, 176..177 = on a ladder, picking,
//   178..179 = rolling a barrel, 180..181 = tasting from a ladle, 182..183 = walking and pushing a bar, 184..185 = standing and pushing it,
//   186..187 = on a stool with the fiddle, 188..189 = sitting, telling a story with both hands, 190..191 = sitting, clinking mugs and drinking,
//   192..193 = a couple dancing, 194..195 = drawing beer at a tap (TavernWork),
//   196..197 = thinking over a game of draughts, 198..199 = throwing a ball at skittles, 200 = jumping for joy, 201 = sorry about the last pin,
//   202..203 = asleep in an armchair, 204..205 = on the ground, piling up mugs, 206..207 = standing, drinking juice (InnWork),
//   208..209 = up to a lantern with a long pole, 210..211 = scrubbing a deck with a mop (HarbourWork),
//   212..213 = laying fish out on a counter, 214..215 = calling over the market, 216..217 = chasing a gull, 218..219 = pointing at a fish (MarketWork),
//   260..261 = testing hot water with a toe, 262..263 = sitting in it, 264..265 = asleep in it, 266..267 = feet in the water (BathWork),
//   220..221 = writing on a board with chalk, 222..223 = a hand to the hat, 224..225 = writing into a book (OfficeView),
//   226..227 = with a pig on a leash, .0 = standing (TruffleWork),
//   228..229 = turning a crank, 230..231 = tasting salt and regretting it, 232..233 = walking with a yoke (SaltWork),
//   234..235 = treading clay, 236..237 = sitting, a jug between the hands, 238..239 = puzzled by a crooked one (PotteryWork),
//   240..241 = an ear at the kiln, 242..243 = a boot stuck in tar (TarWork),
//   244..245 = a grape and an innocent face, 246..249 = treading grapes with the right (left) arm around the other one (WineWork),
//   250..251 = on one knee, toasting bread on a long fork (IronWork),
//   252..253 = shoeing a horse, 254..255 = at the lever of the bellows (ForgeWork), 256..257 = brushing a horse (StudNode),
//   268..269 = grinding in a mortar sitting, 270..271 = holding up scales with one eye shut, 272..273 = a sneeze (SpiceWork),
//   278..279 = running, 280..281 = walking and waving, 282 (axe in the log) .. 283 (over the head) (GovernorView),
//   284..285 = at attention with a halberd, 286..287 = marching with it, 288..289 = walking with a lantern in the left hand,
//   290..291 = lifting the lantern and looking around, 292..293 = the left hand to the heart, 294..295 = asleep on the halberd,
//   296..297 = a wooden sword against a dummy, 298..299 = and stuck in it, 300..301 = polishing a shield, 302..303 = a hand
//   above the eyes, 304..305 = giving orders (WatchView),
//   318..319 = holding the hat, 320..321 = ramming a gun, 322..323 = looking into it, 324..325 = with a match on a long stick,
//   326..327 = rubbing bronze, 328..329 = pulling with all their weight (BatteryView),
//   330..331 = steering in an armchair, 332..333 = waving from it (HelmMode),
//   334..335 = running with a full pail, 336..337 = emptying it with a swing, 338..339 = in the air over the rail of a ship,
//   340..341 = afloat, paddling (BattleCrew),
//   342..343 = on the watch with a big ladle, 344 / 346 / 348 = a stroke from the side of the hand, from the other one, from above, 350 / 352 / 354 =
//   parried at the other side, at the side of the hand, over the head, 356..357 = bonked, 358..359 = on a rope through the air (BoardingView),
//   360..375 = in the castle: push-ups, cards, soup, a whetstone, the bell rope, boots, a kitchen knife, a helmet as a mirror (GarrisonView),
//   384..389 = something round between both hands, sitting, standing, walking (PersonPose.around),
//   390..395 = leaning over a table, with both hands, the right or the left one at work (PersonPose.over),
//   306..307 = on tiptoe with a barrel, 308..309 = on one knee with the fingers in the ears, 310..311 = shaking a sieve,
//   312..313 = black with soot: first stiff, then a cough, 314..315 = looking up at fireworks, 316..317 = standing with the
//   fingers in the ears (PowderWork). 128 more in INSTANCE_CUSTOM.y = soot on everything but the eyes,
//   274..275 = lifting wet cloth out of a vat, 276..277 = blue hands, and then a blue cheek (DyeWork),
//   258..259 = pouring a thin stream from a jug, on one leg (OilWork),
//   162..163 = at an anvil, 164..165 = pushing a barrow, 156..157 = sitting at a grindstone, 158..159 = milking on a low stool, 160..161 = pulling at a rope, braced,
//   150..151 = stroking a cat, 152..153 = pouring a sack out, 154..155 = walking with a sack on the right shoulder (these numbers are in PersonPose as well)
shader_type spatial;
render_mode cull_back;

const vec3 SHIRTS[8] = {
	vec3(0.62, 0.24, 0.19), vec3(0.33, 0.47, 0.62), vec3(0.74, 0.58, 0.26), vec3(0.90, 0.86, 0.76),
	vec3(0.40, 0.50, 0.30), vec3(0.60, 0.44, 0.30), vec3(0.24, 0.34, 0.48), vec3(0.74, 0.42, 0.28) };
const vec3 TROUSERS[6] = {
	vec3(0.36, 0.26, 0.17), vec3(0.38, 0.37, 0.36), vec3(0.23, 0.34, 0.50), vec3(0.50, 0.36, 0.24),
	vec3(0.50, 0.23, 0.18), vec3(0.34, 0.44, 0.24) };
const vec3 SKINS[4] = { vec3(0.97, 0.76, 0.60), vec3(0.90, 0.67, 0.50), vec3(0.71, 0.48, 0.34), vec3(0.42, 0.28, 0.21) };
// the last one: dyed blue
const vec3 COATS[9] = {
	vec3(0.60, 0.40, 0.23), vec3(0.46, 0.24, 0.15), vec3(0.42, 0.49, 0.26), vec3(0.38, 0.47, 0.56),
	vec3(0.63, 0.42, 0.25), vec3(0.60, 0.26, 0.17), vec3(0.55, 0.36, 0.20), vec3(0.44, 0.33, 0.25), vec3(0.17, 0.31, 0.66) };
const vec3 HAIRS[6] = {
	vec3(0.27, 0.17, 0.11), vec3(0.44, 0.29, 0.19), vec3(0.83, 0.66, 0.36), vec3(0.62, 0.28, 0.14),
	vec3(0.15, 0.13, 0.13), vec3(0.74, 0.74, 0.73) };  // the last one: grey, for elders

const float HIP = 0.65;
const float KNEE = 0.35;
const float SHOULDER = 1.1;
const float ELBOW = 0.84;
const float HAND = 0.585;
const float NECK = 1.2;
const float ARM_X = 0.33;

varying vec3 tint;
varying vec3 local_pos;
varying flat float smeared;  // a blue hand on the cheek
varying flat float soot;
varying flat float glow;  // flames and red-hot iron

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

// Turns around the x axis: a positive angle moves what hangs down backwards and what stands up forwards.
void turn_x(inout vec3 v, inout vec3 n, float angle, float y, float z) {
	float c = cos(angle);
	float s = sin(angle);
	vec2 d = vec2(v.y - y, v.z - z);
	v = vec3(v.x, y + d.x * c - d.y * s, z + d.x * s + d.y * c);
	n = vec3(n.x, n.y * c - n.z * s, n.y * s + n.z * c);
}

void turn_y(inout vec3 v, inout vec3 n, float angle, float x) {
	float c = cos(angle);
	float s = sin(angle);
	float d = v.x - x;
	v = vec3(x + d * c + v.z * s, v.y, v.z * c - d * s);
	n = vec3(n.x * c + n.z * s, n.y, n.z * c - n.x * s);
}

void turn_z(inout vec3 v, inout vec3 n, float angle, float x, float y) {
	float c = cos(angle);
	float s = sin(angle);
	vec2 d = v.xy - vec2(x, y);
	v = vec3(x + d.x * c - d.y * s, y + d.x * s + d.y * c, v.z);
	n = vec3(n.x * c - n.y * s, n.x * s + n.y * c, n.z);
}

// The angles that bring a hand to a height and so far ahead: of the upper arm, of the elbow, and towards the middle (in_: how far
// the hand is inside of the shoulder). Before the body bends.
vec3 reach_to(float high, float far, float in_, float bend) {
	vec2 to = vec2(high - HIP, far);
	to = vec2(to.x * cos(bend) + to.y * sin(bend), to.y * cos(bend) - to.x * sin(bend));
	to.x += HIP - SHOULDER;
	float ahead = length(vec2(in_, to.y));
	const float UPPER = 0.26;
	const float FORE = 0.255;
	float d = min(length(vec2(ahead, to.x)), 0.512);
	float e = acos(clamp((d * d - UPPER * UPPER - FORE * FORE) / (2.0 * UPPER * FORE), -1.0, 1.0));
	return vec3(-(atan(ahead, -to.x) - atan(FORE * sin(e), UPPER + FORE * cos(e))), -e, atan(in_, to.y));
}

void vertex() {
	int slot = int(round(UV.x));
	int bone = int(round(UV.y));
	int lower = int(round(INSTANCE_CUSTOM.y));
	soot = lower >= 128 && slot != 5 && slot != 6 && slot != 10 ? 1.0 : 0.0;
	lower %= 128;
	int head = int(round(INSTANCE_CUSTOM.z));
	float seed = fract(float(INSTANCE_ID) * 0.6180339 + INSTANCE_CUSTOM.x * 0.13);
	float pose = INSTANCE_CUSTOM.w;
	if (pose > 117.5 && pose < 119.5) {
		pose -= 66.0;
	}
	bool lying = pose > 22.5 && pose < 23.5;
	vec3 skin = SKINS[(lower / 16) % 4];
	tint = COLOR.rgb;
	smeared = slot == 3 && bone == 1 && pose > 276.5 && pose < 277.5 ? 1.0 : 0.0;
	glow = slot == 10 ? 1.0 : 0.0;
	if (slot == 1) {
		tint *= SHIRTS[clamp(int(round(INSTANCE_CUSTOM.x)), 0, 7)];
	} else if (slot == 2) {
		tint *= TROUSERS[clamp(lower % 16, 0, 5)];
	} else if (slot == 3) {
		tint *= skin;
	} else if (slot == 4) {
		tint *= HAIRS[clamp(head % 8, 0, 5)];
	} else if (slot == 10) {
		tint *= 0.9 + 0.1 * sin(TIME * 13.0 + seed * 40.0);
	} else if (slot == 9) {
		tint *= COATS[clamp(int(round(INSTANCE_CUSTOM.x)), 0, 8)];
	} else if (slot >= 7) {
		// worn out: faded boots, one with a patch, and a toe looks out of the other one
		if (lower >= 64) {
			bool left = bone % 2 == 0;
			tint = slot == 8 ? vec3(0.53, 0.47, 0.38) * (left && NORMAL.z > 0.5 ? 0.78 : 1.0) : vec3(0.44, 0.38, 0.31);
			if (slot == 7 && !left && NORMAL.z > 0.5) {
				tint = skin;
			}
		}
	} else if (slot >= 5) {
		// eyes: they blink now and then, and are shut in bed
		bool shut = lying || (pose > 201.999 && pose < 203.5) || (pose > 263.999 && pose < 265.5) || (pose > 270.05 && pose < 271.5 && VERTEX.x > 0.0) || (pose > 272.3 && pose < 272.75) || (pose > 294.03 && pose < 294.86) || (pose > 307.999 && pose < 309.5) || (pose > 315.999 && pose < 317.5) || fract(TIME * 0.23 + seed) < 0.035;
		tint = shut ? skin * 0.93 : slot == 5 ? vec3(0.95, 0.94, 0.90) : vec3(0.17, 0.12, 0.10);
	}
	if (pose > 245.5 && pose < 249.5 && (slot == 7 || slot == 8 || bone == 8 || bone == 9)) {
		// barefoot, trousers rolled up, and purple to the calves
		tint = mix(skin, vec3(0.40, 0.11, 0.32), 0.8 - 0.55 * smoothstep(0.1, 0.34, VERTEX.y));
	}
	if (pose > 259.5 && pose < 267.5 && (slot == 7 || slot == 8)) {
		// the wooden shoes stay on the deck
		tint = skin;
	}
	local_pos = VERTEX;

	// the angles of the joints; left and right in x and y. Negative = forwards.
	vec2 arm = vec2(0.0);
	vec2 elbow = vec2(-0.15);
	vec2 hip = vec2(0.0);
	vec2 knee = vec2(0.0);
	float grip = 0.0;     // both hands towards the middle
	vec2 spread = vec2(0.06);  // arms away from the body
	float swing = 0.0;    // the right arm across the body (or, below 0, away from it)
	float bend = 0.0;
	float twist = 0.0;
	float lean = 0.0;
	float nod = 0.0;
	float wrist = 0.0;
	float slide = 0.0;
	float roll = 0.0;     // of the tool around its handle
	float arrow = 0.0;    // how far the string is drawn (m)
	float turned = 0.0;   // of the left arm and the head, against the twist of the body
	float jump = 0.0;     // off the ground (m)
	float whirl = 0.0;    // of the whole person
	float splay = 0.0;    // of the knees, with the shins folded under them
	bool feet_down = true;
	bool straight = false;  // the tool points ahead, however far the hands are turned in
	if (pose < 0.5) {
		// standing: breathes, looks around a little
		float t = TIME * 0.9 + seed * 40.0;
		bend = 0.015 * sin(t * 1.3);
		lean = 0.018 * sin(t * 0.37);
		arm = vec2(0.03 * sin(t * 1.3), -0.03 * sin(t * 1.3));
		nod = 0.05 * sin(t * 0.6);
	} else if (pose > 167.5) {
		// in three parts: one chain of all the poses is too deep for some graphics drivers
		if (pose > 317.5) {
			// the gunners, and whoever wears a hat near them
			int kind = int(floor(pose * 0.5)) * 2;
			float t = pose - float(kind);
			float a = t * TAU;
			float s = sin(a);
			if (kind >= 384) {
				// both hands hold something round before the breast (PersonPose.around): in the whole 64ths is how high the
				// hands are (for who walks: where the step is), in what is left how wide it is
				float whole = floor(t * 64.0);
				float wide = fract(t * 64.0) * 0.25;
				float high = kind == 388 ? 0.93 : 0.5 + 0.8 * whole / 63.0;
				float far = kind == 384 ? 0.48 : 0.36;
				if (kind == 384) {
					feet_down = false;
					hip = vec2(-1.47, -1.4);
					knee = vec2(1.4, 1.15 + 0.28 * sin(TIME * 14.0));
					bend = 0.24;
					nod = 0.1;
				} else if (kind == 388) {
					float go = whole / 64.0 * TAU;
					hip = vec2(sin(go), -sin(go)) * 0.45 - 0.08;
					knee = 0.15 + 0.8 * vec2(max(-cos(go), 0.0), max(cos(go), 0.0));
				}
				if (kind >= 390) {
					// leaning over a table: both hands (390), or the right (392) or the left one (394) is at work and the other one
					// rests; in the whole 64ths is how far it is, in what is left where to the side (PersonPose.over)
					high = 0.86;
					far = 0.3 + 0.4 * whole / 63.0;
					bend = 0.36;
					nod = 0.1;
					hip = vec2(-0.06, 0.12);
					knee = vec2(0.1, 0.04);
				}
				vec3 one = reach_to(high, far, ARM_X - wide, bend);
				arm = vec2(one.x);
				elbow = vec2(one.y);
				grip = one.z;
				spread = vec2(0.0);
				if (kind >= 392) {
					float x = fract(t * 64.0) * 0.5 - 0.25;
					one = reach_to(high, far, kind == 392 ? ARM_X - x : ARM_X + x, bend);
					vec3 rests = reach_to(0.8, 0.36, ARM_X - 0.24, bend);
					arm = kind == 392 ? vec2(rests.x, one.x) : vec2(one.x, rests.x);
					elbow = kind == 392 ? vec2(rests.y, one.y) : vec2(one.y, rests.y);
					grip = kind == 392 ? rests.z : one.z;
					swing = kind == 392 ? one.z - rests.z : rests.z - one.z;
				}
			} else if (kind >= 342) {
				// with a big ladle against another one (BoardingView)
				float raise = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.9, 1.0, t));
				float hit = smoothstep(0.72, 0.9, t);
				hip = vec2(-0.42, 0.34);
				knee = vec2(0.5, 0.16);
				arm = vec2(-0.55 + 0.05 * s, -0.95);
				elbow = vec2(-1.1, -0.75);
				spread = vec2(0.35, 0.05);
				wrist = 0.35;
				bend = 0.06;
				if (kind >= 360) {
					// the castle (GarrisonView)
					hip = vec2(-1.47);
					knee = vec2(1.35);
					wrist = 0.0;
					spread = vec2(0.08);
					feet_down = false;
					if (kind == 360) {
						// push-ups, the whole figure lies on the hands: the same angles are in GarrisonView.lowered
						float u = 1.1 * (0.5 - 0.5 * cos(a));
						hip = vec2(0.0);
						knee = vec2(0.0);
						arm = vec2(-1.57 + u);
						elbow = vec2(-2.0 * u);
						spread = vec2(0.25 * u);
						grip = 0.0;
						bend = 0.0;
						nod = -0.55;
					} else if (kind == 362) {
						// cards: a look, a card goes onto the table, and the face gives nothing away. Almost nothing.
						float play = smoothstep(0.3, 0.4, t) * (1.0 - smoothstep(0.52, 0.62, t));
						arm = vec2(-0.8, mix(-0.7, -1.05, play));
						elbow = vec2(-1.25, mix(-1.3, -0.5, play));
						grip = 0.35;
						bend = 0.1 + 0.12 * play;
						nod = 0.28 - 0.3 * smoothstep(0.66, 0.72, t) * (1.0 - smoothstep(0.9, 0.96, t));
						turned = 0.35 * smoothstep(0.68, 0.74, t) * (1.0 - smoothstep(0.86, 0.94, t)) * sign(seed - 0.5);
					} else if (kind == 364) {
						// soup: down into the bowl, up, and it is hot
						float up = smoothstep(0.2, 0.45, t) * (1.0 - smoothstep(0.75, 0.95, t));
						arm = vec2(-0.75, mix(-0.85, -1.05, up));
						elbow = vec2(-0.95, mix(-0.75, -1.75, up));
						swing = 0.35 * up;
						grip = 0.25;
						bend = 0.22 - 0.06 * up;
						nod = 0.25 + 0.05 * sin(TIME * 9.0) * up;
					} else if (kind == 368) {
						// at the bell rope: up on the toes with it, and down with all one's weight
						float pull = 0.5 - 0.5 * cos(a);
						feet_down = true;
						hip = vec2(-0.55 * pull);
						knee = vec2(0.95 * pull);
						arm = vec2(mix(-2.85, -1.2, pull), mix(-2.7, -1.05, pull));
						elbow = vec2(mix(-0.12, -1.35, pull));
						spread = vec2(0.02);
						grip = 0.2;
						bend = 0.16 * pull;
						nod = mix(-0.5, 0.05, pull);
					} else if (kind == 370) {
						// a boot over one hand, the cloth goes round and round; then it is held up against the light
						float look = smoothstep(0.74, 0.82, t) * (1.0 - smoothstep(0.94, 1.0, t));
						float go = t * TAU * 5.0;
						arm = vec2(mix(-0.7, -1.35, look), -0.72 + 0.2 * sin(go) * (1.0 - look));
						elbow = vec2(mix(-1.05, -0.8, look), mix(-1.0 + 0.22 * cos(go), -0.5, look));
						swing = 0.5 * (1.0 - look);
						grip = 0.25;
						bend = 0.2 - 0.16 * look;
						nod = 0.32 - 0.35 * look;
						turned = 0.3 * look;
					} else if (kind == 374) {
						// a helmet over one hand is polished; then it is a mirror: from the left, from the right, and a hand through the hair
						float look = smoothstep(0.5, 0.57, t) * (1.0 - smoothstep(0.95, 1.0, t));
						float hair = smoothstep(0.72, 0.77, t) * (1.0 - smoothstep(0.88, 0.93, t));
						float go = t * TAU * 6.0;
						arm = vec2(mix(-0.7, -1.3, look), mix(-0.72 + 0.2 * sin(go) * (1.0 - look), -2.15, hair));
						elbow = vec2(mix(-1.05, -0.75, look), mix(mix(-1.0 + 0.22 * cos(go), -0.5, look), -2.1 + 0.25 * sin(t * 90.0), hair));
						swing = 0.5 * (1.0 - look);
						grip = 0.25;
						bend = 0.2 - 0.18 * look;
						nod = 0.32 - 0.3 * look;
						turned = look * 0.45 * (smoothstep(0.57, 0.6, t) * (1.0 - smoothstep(0.63, 0.66, t)) - smoothstep(0.64, 0.67, t) * (1.0 - smoothstep(0.7, 0.73, t)));
						lean = -0.12 * look * sin((t - 0.57) * 20.0);
					} else if (kind == 372) {
						// the knife goes up and down, then everything is pushed aside with the blade
						float cut = abs(sin(t * TAU * 3.2)) * (1.0 - smoothstep(0.76, 0.8, t));
						float away = smoothstep(0.8, 0.86, t) * (1.0 - smoothstep(0.94, 1.0, t));
						feet_down = true;
						hip = vec2(-0.08, 0.1);
						knee = vec2(0.14, 0.05);
						arm = vec2(-0.62, -0.72 - 0.22 * cut);
						elbow = vec2(-0.95, -0.8 - 0.4 * cut);
						swing = 0.3 - 0.75 * away;
						grip = 0.3;
						bend = 0.2;
						nod = 0.34;
					} else {
						// a stone goes along the blade over the knees, then a thumb tries the edge
						float tries = smoothstep(0.78, 0.84, t) * (1.0 - smoothstep(0.94, 1.0, t));
						float go = sin(t * TAU * 5.0) * (1.0 - tries);
						arm = vec2(-0.72, -0.72 - 0.3 * go);
						elbow = vec2(-0.85, -0.7 + 0.3 * go);
						swing = 0.55;
						grip = 0.3;
						bend = 0.24 + 0.05 * go;
						nod = 0.3 + 0.1 * tries;
					}
				} else if (kind == 342) {
					// on the watch, from one foot to the other
					wrist += 0.1 * s;
					arm.y += 0.05 * s;
					knee += 0.07 * sin(2.0 * a);
					lean = 0.05 * s;
				} else if (kind == 344) {
					// from the side of the hand that holds it, wide and flat
					arm.y = mix(-0.95, mix(-1.75, -1.3, hit), raise);
					elbow.y = mix(-0.75, mix(-0.35, -0.08, hit), raise);
					swing = mix(-1.95, 0.35, hit) * raise;
					twist = mix(-0.2, 0.45, hit) * raise;
					wrist = mix(0.35, mix(1.6, 1.25, hit), raise);
					bend = mix(0.0, 0.18, hit);
					lean = mix(0.22, -0.1, hit) * raise;
					turned = -twist * 0.8;
				} else if (kind == 346) {
					// from the other side, over the other arm
					arm.y = mix(-0.95, mix(-1.7, -1.35, hit), raise);
					elbow.y = mix(-0.75, mix(-0.7, -0.08, hit), raise);
					swing = mix(1.3, -0.45, hit) * raise;
					twist = mix(0.55, -0.35, hit) * raise;
					wrist = mix(0.35, mix(1.95, 1.25, hit), raise);
					bend = mix(0.0, 0.18, hit);
					lean = mix(-0.22, 0.1, hit) * raise;
					turned = -twist * 0.8;
				} else if (kind == 348) {
					// from above, with everything there is
					arm.y = mix(-0.95, mix(-2.9, -1.25, hit), raise);
					elbow.y = mix(-0.75, mix(-0.55, -0.08, hit), raise);
					arm.x = mix(-0.55, mix(-2.5, -1.1, hit), raise);
					wrist = mix(0.35, mix(1.95, 1.15, hit), raise);
					bend = mix(-0.16, 0.34, hit) * raise;
					jump = 0.22 * smoothstep(0.6, 0.74, t) * (1.0 - smoothstep(0.78, 0.88, t));
				} else if (kind == 350 || kind == 352) {
					// held upright at one side
					float up = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.85, 1.0, t));
					float to = kind == 350 ? 1.35 : -0.75;
					arm.y = mix(-0.95, -1.3, up);
					elbow.y = mix(-0.75, -0.5, up);
					wrist = mix(0.35, 0.22, up);
					swing = to * up;
					twist = to * 0.25 * up;
					turned = -twist;
					lean = -0.08 * sign(to) * up;
				} else if (kind == 354) {
					// over the head, like a roof
					float up = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.85, 1.0, t));
					arm.y = mix(-0.95, -2.25, up);
					elbow.y = mix(-0.75, -0.45, up);
					arm.x = mix(-0.55, -2.1, up);
					wrist = mix(0.35, -0.35, up);
					grip = 0.3 * up;
					knee += 0.3 * up;
					hip.x -= 0.15 * up;
					nod = -0.2 * up;
				} else if (kind == 356) {
					// bonked: back, round and round, and a shake of the head
					float e = 1.0 - smoothstep(0.8, 1.0, t);
					float away = smoothstep(0.0, 0.12, t) * e;
					bend = mix(0.06, -0.26, away);
					lean = 0.24 * sin(t * 19.0) * away;
					nod = 0.3 * sin(t * 17.0 + 1.0) * away;
					turned = 0.4 * sin(t * 25.0) * away;
					arm = mix(arm, vec2(-0.7, -0.25) + 0.3 * sin(t * 15.0), away);
					elbow = mix(elbow, vec2(-0.35), away);
					spread = mix(spread, vec2(0.75, 0.6), away);
				} else {
					// on a rope through the air: hands high, legs ahead
					arm = vec2(-2.75, -2.75);
					elbow = vec2(-0.25);
					grip = 0.45;
					spread = vec2(0.0);
					hip = vec2(-0.85, -0.45) + 0.2 * vec2(s, -s);
					knee = vec2(0.5, 0.75);
					bend = -0.15;
					wrist = 1.4;
					feet_down = false;
				}
			} else if (kind == 318) {
				// down, both hands on the hat, one eye open
				float up = smoothstep(0.75, 1.0, t);
				arm = vec2(-2.5 * (1.0 - up)) + 0.03 * sin(TIME * 15.0);
				elbow = vec2(-1.2 * (1.0 - up) - 0.15);
				spread = vec2(0.3 * (1.0 - up));
				grip = 0.35 * (1.0 - up);
				hip = vec2(-0.5) * (1.0 - up);
				knee = vec2(0.95) * (1.0 - up);
				bend = 0.22 * (1.0 - up);
				nod = 0.16 * (1.0 - up);
				turned = 0.25 * sin(TIME * 2.0) * (1.0 - up);
			} else if (kind == 320) {
				// a long pole into the gun: in slowly, home with a push, and out again
				float in_ = 0.5 - 0.5 * cos(a);
				arm = vec2(-0.12 - 0.72 * in_, -0.3 - 0.72 * in_);
				elbow = vec2(-1.0 + 0.6 * in_, -0.95 + 0.6 * in_);
				bend = 0.16 + 0.24 * in_;
				wrist = 1.17 + 0.1 * in_ - bend;
				grip = 0.55;
				nod = 0.05;
				hip = vec2(-0.45, 0.28) * (0.6 + 0.4 * in_);
				knee = vec2(0.5, 0.12) * (0.6 + 0.4 * in_);
			} else if (kind == 322) {
				// hands on the knees, the head as near as it goes, one eye and then the other; and out again with a start
				float down = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.78, 0.82, t));
				float start = smoothstep(0.78, 0.82, t) * (1.0 - smoothstep(0.94, 1.0, t));
				bend = 0.82 * down - 0.25 * start;
				nod = -0.62 * down;
				turned = (0.4 * sin(t * 38.0)) * down;
				lean = 0.1 * sin(t * 19.0) * down;
				arm = vec2(-0.75 * down - 2.2 * start);
				elbow = vec2(-0.25 - 0.5 * start);
				spread = vec2(0.1 + 0.5 * start);
				hip = vec2(-0.35 * down);
				knee = vec2(0.5 * down);
			} else if (kind == 324) {
				// the match at the end of a long arm, everything else as far away as possible
				float out_ = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.82, 0.95, t));
				arm = vec2(-1.95, -0.2 - 1.05 * out_);
				elbow = vec2(-1.95, -0.6 + 0.45 * out_);
				spread = vec2(0.32, 0.0);
				bend = 0.04 + 0.08 * out_;
				wrist = 0.8 + 0.42 * out_ - bend;
				swing = 0.1;
				turned = -0.75 * out_;
				nod = 0.22 * out_;
				hip = vec2(0.3, -0.35) * out_;
				knee = vec2(0.15, 0.3) * out_;
			} else if (kind == 326) {
				// round and round over the bronze
				arm = vec2(-0.75, -0.95 + 0.2 * s);
				elbow = vec2(-0.35, -0.42 + 0.22 * cos(a));
				spread = vec2(0.12, 0.05 + 0.16 * cos(a));
				bend = 0.26 + 0.04 * s;
				nod = 0.16;
				twist = 0.1 * s;
				hip = vec2(-0.2, 0.12);
				knee = vec2(0.24, 0.08);
			} else if (kind >= 334) {
				float c = cos(a);
				if (kind == 334) {
					// quick, and still nothing is spilled
					hip = vec2(s, -s) * 0.7 - 0.2;
					knee = 0.35 + 1.15 * vec2(max(-c, 0.0), max(c, 0.0));
					arm = vec2(-0.55 + 0.05 * s);
					elbow = vec2(-0.65);
					grip = 0.42;
					bend = -0.06;
					nod = 0.1;
					jump = 0.03 * abs(c);
				} else if (kind == 336) {
					float back = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.34, 0.5, t));
					float forth = smoothstep(0.34, 0.5, t) * (1.0 - smoothstep(0.75, 1.0, t));
					arm = vec2(-0.55 + 0.45 * back - 0.95 * forth);
					elbow = vec2(-0.65 + 0.1 * back + 0.4 * forth);
					grip = 0.42;
					bend = -0.1 * back + 0.3 * forth;
					hip = vec2(-0.5, 0.35) * (0.3 + 0.7 * forth);
					knee = vec2(0.55, 0.1) * (0.3 + 0.7 * forth);
				} else if (kind == 338) {
					// arms round and round, the legs still run
					feet_down = false;
					hip = vec2(s, -s) * 1.0 - 0.3;
					knee = 0.5 + 0.9 * vec2(max(-c, 0.0), max(c, 0.0));
					arm = vec2(-2.6) + vec2(0.7 * s, -0.7 * c);
					elbow = vec2(-0.3);
					spread = vec2(0.55);
					bend = 0.12;
					nod = -0.15;
				} else {
					feet_down = false;
					hip = vec2(s, -s) * 0.4;
					knee = vec2(0.3) + vec2(s, -s) * 0.2;
					arm = vec2(-1.25) + vec2(0.45, -0.45) * s;
					elbow = vec2(-0.5) + vec2(-0.4, 0.4) * c;
					spread = vec2(0.25);
					bend = 0.3;
					nod = -0.35;
				}
			} else if (kind >= 330) {
				// one does not get up for the sea
				feet_down = false;
				hip = vec2(-1.47);
				knee = vec2(1.3);
				bend = 0.03;
				if (kind == 330) {
					arm = vec2(-0.95) + vec2(0.16, -0.16) * s;
					elbow = vec2(-0.5) + vec2(0.2, -0.2) * s;
					grip = 0.3;
					nod = 0.04;
				} else {
					arm = vec2(-0.45, -2.75);
					elbow = vec2(-0.85, -0.3 + 0.4 * s);
					spread = vec2(0.06, 0.25);
					nod = -0.06;
				}
			} else {
				// leaning back with all their weight
				float pull = 0.5 + 0.5 * s;
				arm = vec2(-1.2 + 0.2 * pull);
				elbow = vec2(-0.2 - 0.55 * pull);
				grip = 0.35;
				bend = -0.12 - 0.14 * pull;
				nod = 0.12;
				hip = vec2(-0.55, 0.2);
				knee = vec2(0.5, 0.35 + 0.2 * pull);
			}
		} else if (pose > 305.5) {
			// at the powder mill, and wherever there is a barrel from it
			int kind = int(floor(pose * 0.5)) * 2;
			float t = pose - float(kind);
			float a = t * TAU;
			float s = sin(a);
			float c = cos(a);
			if (kind == 306) {
				// high knees, short steps, and a look to both sides
				hip = vec2(s, -s) * 0.34 - 0.3;
				knee = 0.42 + 1.05 * vec2(max(-c, 0.0), max(c, 0.0));
				jump = 0.05 + 0.02 * abs(s);
				arm = vec2(-0.85);
				elbow = vec2(-0.85);
				grip = 0.42;
				bend = -0.05;
				lean = 0.07 * s;
				nod = 0.06;
				turned = 0.0;
			} else if (kind == 308 || kind == 316) {
				float shiver = 0.02 * sin(TIME * 17.0 + seed * 40.0);
				arm = vec2(-1.95 + 0.05 * s, -1.95 - 0.05 * s) + shiver;
				elbow = vec2(-1.95);
				spread = vec2(0.32);
				nod = 0.3 + shiver;
				if (kind == 308) {
					hip = vec2(-1.5, -0.12);
					knee = vec2(1.55, 1.72);
					bend = 0.42 + 0.02 * s;
				} else {
					bend = 0.14 + 0.02 * s;
					hip = vec2(-0.2, -0.2);
					knee = vec2(0.36, 0.36);
					lean = 0.04 * sin(a * 0.5);
				}
			} else if (kind == 310) {
				arm = vec2(-0.78) + vec2(0.1, -0.1) * s;
				elbow = vec2(-0.72);
				grip = 0.1;
				lean = 0.09 * s;
				twist = 0.1 * s;
				bend = 0.1;
				nod = 0.22;
				hip = vec2(-0.05, 0.12);
				knee = vec2(0.1, 0.05);
			} else if (kind == 312) {
				// nobody moves; then a cough that shakes the whole figure, and a look at the own hands
				float still = 1.0 - smoothstep(0.24, 0.32, t);
				float cough = smoothstep(0.3, 0.38, t) * (1.0 - smoothstep(0.66, 0.74, t));
				float look = smoothstep(0.72, 0.8, t);
				float shake = pow(max(sin(t * 70.0), 0.0), 2.0) * cough;
				arm = vec2(-0.15 * still - 0.75 * look, -0.15 * still - 1.5 * cough - 0.75 * look);
				elbow = vec2(-0.2 - 0.9 * look, -0.2 - 1.75 * cough - 0.9 * look);
				spread = vec2(0.75 * still + 0.12, 0.75 * still + 0.1);
				grip = 0.2 * cough;
				bend = -0.05 * still + 0.12 * cough + 0.3 * shake;
				nod = 0.2 * shake + 0.35 * look;
				hip = vec2(-0.08, 0.12) * cough;
				knee = vec2(0.2, 0.1) * cough;
				lean = 0.03 * sin(t * 25.0) * look;
			} else {
				// one hand goes up and points, now and then both and a little jump
				float point = smoothstep(0.08, 0.18, t) * (1.0 - smoothstep(0.52, 0.62, t));
				float joy = smoothstep(0.66, 0.72, t) * (1.0 - smoothstep(0.9, 0.98, t));
				arm = vec2(-2.5 * joy, -2.45 * point - 2.6 * joy);
				elbow = vec2(-0.25 - 0.3 * joy * s, -0.12 - 0.2 * joy);
				spread = vec2(0.06 + 0.3 * joy, 0.1 + 0.25 * joy);
				bend = -0.1;
				nod = -0.42 + 0.05 * s;
				turned = 0.12 * sin(TIME * 0.6 + seed * 40.0);
				jump = 0.12 * joy * abs(sin(t * 42.0));
			}
		} else if (pose > 283.5) {
			// the guards
			int kind = int(floor(pose * 0.5)) * 2;
			float t = pose - float(kind);
			float breath = 0.02 * sin(TIME * 1.1 + seed * 40.0);
			if (kind == 284) {
				arm = vec2(0.02, -0.12);
				elbow = vec2(-0.05, -0.5);
				wrist = 0.62;
				spread = vec2(0.03, 0.0);
				bend = -0.03 + breath * 0.4;
				turned = 0.5 * (smoothstep(0.1, 0.2, t) - 2.0 * smoothstep(0.4, 0.55, t) + smoothstep(0.75, 0.85, t));
				nod = -0.04;
			} else if (kind == 286 || kind == 288) {
				// upright, the knees a little high
				float a = t * TAU;
				float s = sin(a);
				float c = cos(a);
				hip = vec2(s, -s) * 0.58 - 0.07;
				knee = 0.1 + 0.95 * vec2(max(-c, 0.0), max(c, 0.0)) * (0.55 + 0.45 * vec2(s, -s));
				bool lamp = kind == 288;
				arm = lamp ? vec2(-0.52 + 0.05 * s, -0.12) : vec2(-0.75 * s, -0.12 + 0.05 * s);
				elbow = vec2(lamp ? -1.05 : -0.25, -0.5);
				wrist = 0.62 - 0.05 * s;
				spread = vec2(lamp ? 0.16 : 0.05, 0.0);
				twist = 0.06 * s;
				bend = lamp ? 0.05 : -0.02;
				turned = lamp ? 0.35 * sin(TIME * 0.8 + seed * 40.0) : 0.0;
			} else if (kind == 290) {
				float up = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.86, 1.0, t));
				arm = vec2(mix(-0.52, -1.38, up), -0.12);
				elbow = vec2(mix(-1.05, -0.19, up), -0.5);
				wrist = 0.62;
				spread = vec2(0.16, 0.0);
				bend = 0.05 + 0.09 * up;
				twist = 0.45 * sin(t * TAU) * up;
				wrist -= 0.09 * up;
				nod = 0.08 * up;
			} else if (kind == 292) {
				float up = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.84, 1.0, t));
				arm = vec2(-0.55 * up, -0.12);
				elbow = vec2(-0.05 - 1.75 * up, -0.5);
				turned = 0.95 * up;
				wrist = 0.62;
				spread = vec2(0.03, 0.0);
				bend = 0.1 * smoothstep(0.3, 0.42, t) * (1.0 - smoothstep(0.55, 0.7, t));
				wrist -= bend;
			} else if (kind == 294) {
				// lower and lower, and up with a start
				float sleep = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.86, 0.89, t));
				float start = smoothstep(0.86, 0.89, t) * (1.0 - smoothstep(0.93, 1.0, t));
				float snore = 0.035 * sin(TIME * 1.6) * sleep;
				arm = vec2(-0.9);
				elbow = vec2(-1.0);
				grip = 0.75;
				bend = 0.05 + 0.24 * sleep + snore;
				wrist = 1.9 - bend;
				nod = 0.45 * sleep - 0.3 * start;
				lean = 0.07 * sin(TIME * 0.8) * sleep;
				hip = vec2(-0.12 * sleep, 0.05);
				knee = vec2(0.2 * sleep, 0.1 * sleep);
				turned = 0.0;
				jump = 0.05 * start;
			} else if (kind == 296) {
				// from the right shoulder down, and back from the left
				float a = fract(t * 2.0);
				float hit = smoothstep(0.34, 0.46, a) * (1.0 - smoothstep(0.66, 0.96, a));
				bool other = t > 0.5;
				arm = vec2(-0.75, mix(-2.35, -1.3, hit));
				elbow = vec2(-1.15, mix(-1.2, -0.12, hit));
				wrist = mix(-0.35, 0.15, hit);
				swing = other ? mix(0.75, 0.1, hit) : mix(-0.3, 0.3, hit);
				turned = 0.45;
				twist = (other ? -1.0 : 1.0) * mix(-0.35, 0.22, hit);
				bend = mix(-0.04, 0.2, hit);
				hip = vec2(-0.4, 0.3) * (0.5 + 0.5 * hit);
				knee = vec2(0.45, 0.1) * (0.5 + 0.5 * hit);
			} else if (kind == 298) {
				// both hands, one foot against it; then it comes out all at once
				float pull = 0.5 + 0.5 * sin(t * 46.0);
				float loose = smoothstep(0.84, 0.88, t);
				float e = 1.0 - loose;
				arm = vec2(-1.3 + 0.12 * pull * e + 0.35 * loose);
				elbow = vec2(-0.15 - 0.35 * pull * e - 0.3 * loose);
				wrist = -0.12;
				grip = 0.5;
				straight = true;
				bend = (-0.08 - 0.16 * pull) * e - 0.42 * loose * (1.0 - smoothstep(0.93, 1.0, t));
				nod = 0.15 * e - 0.2 * loose;
				hip = vec2(-0.5, 0.25) * e + vec2(0.3, -0.45) * loose * (1.0 - smoothstep(0.94, 1.0, t));
				knee = vec2(0.6, 0.12) * e + vec2(0.1, 0.5) * loose * (1.0 - smoothstep(0.94, 1.0, t));
			} else if (kind == 300) {
				float a = t * TAU * 3.0;
				float look = smoothstep(0.76, 0.82, t) * (1.0 - smoothstep(0.95, 1.0, t));
				feet_down = false;
				hip = vec2(-1.42);
				knee = vec2(1.35);
				arm = vec2(-0.62, mix(-0.72 + 0.16 * sin(a), -0.5, look));
				elbow = vec2(-0.75, mix(-0.85 + 0.16 * cos(a), -0.6, look));
				spread = vec2(0.12, 0.1 + 0.1 * cos(a));
				grip = 0.18;
				bend = 0.12 + 0.12 * look;
				nod = 0.22 + 0.1 * look;
				lean = 0.12 * sin(t * 60.0) * look * 0.3;
			} else if (kind == 302) {
				float up = smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.9, 1.0, t));
				arm = vec2(-0.45 * up, -1.85 * up);
				elbow = vec2(-0.15 - 0.7 * up, -0.1 - 1.55 * up);
				swing = 0.35 * up;
				spread = vec2(0.06, 0.1);
				twist = 0.5 * sin(t * TAU) * up;
				bend = 0.08 * up;
			} else {
				// fists on the hips, then an arm goes out: left, no, the other left
				float order = smoothstep(0.42, 0.5, t) * (1.0 - smoothstep(0.86, 0.94, t));
				float beat = sin(t * 60.0) * order;
				arm = vec2(0.32, mix(0.32, -1.5 + 0.12 * beat, order));
				elbow = vec2(-1.25, mix(-1.25, -0.1, order));
				spread = vec2(0.62, mix(0.62, 0.1, order));
				bend = -0.07 + 0.1 * order;
				nod = -0.08 - 0.06 * beat;
				turned = 0.0;
				lean = 0.03 * sin(TIME * 0.7);
			}
		} else if (pose > 281.5) {
			// at the block, the blade right in the middle of it
			float lift = (pose - 282.0) / 0.98;
			float hit = 1.0 - lift;
			arm = vec2(mix(-1.15, -2.5, lift));
			elbow = vec2(mix(-0.05, -1.15, lift));
			wrist = mix(1.05, 0.2, lift);
			grip = mix(0.7, 0.85, lift);
			straight = true;
			bend = mix(0.2, -0.12, lift);
			nod = 0.12 * hit;
			hip = vec2(-0.45, 0.3) * (0.4 + 0.6 * hit);
			knee = vec2(0.5, 0.12) * (0.4 + 0.6 * hit);
		} else if (pose > 277.5) {
			// running (278), and walking with a hand in the air (280)
			bool run = pose < 279.5;
			float a = (pose - (run ? 278.0 : 280.0)) * TAU;
			float s = sin(a);
			float c = cos(a);
			if (run) {
				hip = vec2(s, -s) * 0.86 - 0.16;
				knee = 0.3 + 1.35 * vec2(max(-c, 0.0), max(c, 0.0));
				arm = vec2(-s, s) * 0.85 + 0.1;
				elbow = vec2(-1.35);
				twist = 0.18 * s;
				bend = 0.2;
				nod = -0.12;
				jump = 0.06 * abs(c);
			} else {
				hip = vec2(s, -s) * 0.56 - 0.06;
				knee = 0.12 + 0.95 * vec2(max(-c, 0.0), max(c, 0.0)) * (0.55 + 0.45 * vec2(s, -s));
				arm = vec2(-0.5 * s, -2.8);
				spread.y = -0.4;
				elbow = vec2(-0.35, -0.35 + 0.45 * sin(TIME * 10.0));
				twist = 0.08 * s;
				bend = 0.03;
			}
		} else if (pose > 167.5 && pose < 169.5) {
			// both hands at a spyglass before the eye
			arm = vec2(-1.55, -1.25);
			elbow = vec2(-0.75, -1.35);
			grip = 0.62;
			bend = 0.03 * sin(TIME * 0.7);
		} else if (pose > 275.5) {
			// how blue these hands are; the cheek itches; and one shrugs
			float t = pose - 276.0;
			float look = smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.34, 0.42, t));
			float cheek = smoothstep(0.36, 0.46, t) * (1.0 - smoothstep(0.6, 0.7, t));
			float shrug = smoothstep(0.7, 0.78, t) * (1.0 - smoothstep(0.92, 1.0, t));
			arm = vec2(-0.75 * look - 0.25 * shrug, -0.75 * look - 1.35 * cheek - 0.25 * shrug);
			elbow = vec2(-0.15 - 1.0 * look - 1.0 * shrug, -0.15 - 1.0 * look - 1.95 * cheek - 1.0 * shrug + 0.12 * sin(t * 130.0) * cheek);
			spread = vec2(0.1 + 0.1 * look + 0.55 * shrug, 0.1 + 0.1 * look + 0.55 * shrug);
			grip = 0.3 * cheek;
			nod = 0.4 * look - 0.05 * cheek - 0.05 * shrug;
			lean = 0.05 * sin(t * TAU * 1.5) * look + 0.05 * cheek;
		} else if (pose > 273.5) {
			// something heavy and wet comes out of a vat (PersonPose.lift)
			float t = pose - 274.0;
			float up = smoothstep(0.05, 0.42, t) * (1.0 - smoothstep(0.9, 1.0, t));
			float shake = sin(t * 90.0) * 0.02 * up;
			arm = vec2(-0.85 - 1.5 * up + shake);
			elbow = vec2(-0.35 + 0.1 * up);
			grip = 0.35;
			bend = 0.3 - 0.36 * up;
			nod = -0.12 * up;
			hip = vec2(-0.1, 0.18);
			knee = vec2(0.14, 0.04);
		} else if (pose > 271.5) {
			// it tickles, it comes, it is there: the head goes back, the hands to the nose, then everything goes forwards at once
			float t = pose - 272.0;
			float comes = smoothstep(0.05, 0.42, t) * (1.0 - smoothstep(0.47, 0.51, t));
			float bang = smoothstep(0.48, 0.53, t) * (1.0 - smoothstep(0.64, 0.92, t));
			float at_nose = smoothstep(0.02, 0.2, t) * (1.0 - smoothstep(0.8, 0.98, t));
			float shiver = sin(t * 170.0) * comes * 0.03;
			arm = vec2(-1.15 * at_nose - 0.25 * bang + 0.3 * comes) + shiver;
			elbow = vec2(-0.15 - 1.75 * at_nose);
			grip = 0.55 * at_nose;
			bend = -0.2 * comes + 0.62 * bang;
			nod = -0.42 * comes + 0.4 * bang + shiver;
			hip = vec2(-0.1 * bang, 0.22 * bang);
			knee = vec2(0.22 * bang, 0.1 * bang);
		} else if (pose > 269.5) {
			// the scales high in one hand, one eye shut, and one more grain (PersonPose.weigh)
			float t = pose - 270.0;
			float add = smoothstep(0.2, 0.4, t) * (1.0 - smoothstep(0.55, 0.75, t));
			arm = vec2(-0.7 - 0.5 * add, -1.5);
			elbow = vec2(-1.1 + 0.3 * add, -0.35);
			spread = vec2(0.06, 0.1);
			nod = -0.04;
			lean = 0.05 + 0.03 * sin(t * TAU);
		} else if (pose > 267.5) {
			// on the stool, round and round (PersonPose.grind)
			float s = cos((pose - 268.0) * TAU);
			feet_down = false;
			hip = vec2(-1.47, -1.47);
			knee = vec2(1.38);
			spread = vec2(0.1);
			arm = vec2(-0.82 + 0.13 * s);
			elbow = vec2(-0.72 - 0.1 * s);
			grip = 0.62;
			bend = 0.2 + 0.05 * s;
			nod = 0.2;
			turned = 0.07 * sin((pose - 268.0) * TAU);
		} else if (pose > 265.5) {
			// on the edge of the deck: the feet stir the warm water by turns, leaning back on both hands
			float s = sin((pose - 266.0) * TAU);
			feet_down = false;
			hip = vec2(-1.42, -1.42);
			knee = vec2(1.22) + vec2(0.3, -0.3) * s;
			arm = vec2(0.42);
			elbow = vec2(-0.12);
			spread = vec2(0.3);
			bend = -0.13;
			lean = 0.03 * s;
			nod = 0.05 + 0.03 * sin(TIME * 0.7 + seed * 40.0);
		} else if (pose > 263.5) {
			// asleep in the hot water, only the nose keeps watch
			float breath = 0.5 - 0.5 * cos((pose - 264.0) * TAU);
			feet_down = false;
			hip = vec2(-1.3);
			knee = vec2(0.7);
			arm = vec2(-0.45 - 0.05 * breath);
			elbow = vec2(-0.7);
			spread = vec2(0.45);
			bend = -0.2 - 0.03 * breath;
			nod = -0.12 + 0.06 * breath;
		} else if (pose > 261.5) {
			// up to the shoulders in it, both arms float; now and then a hand pours some over the shoulder
			float t = pose - 262.0;
			float w = smoothstep(0.55, 0.68, t) * (1.0 - smoothstep(0.82, 0.96, t));
			float s = sin(t * TAU);
			feet_down = false;
			hip = vec2(-1.3);
			knee = vec2(0.75);
			arm = vec2(-0.95 + 0.08 * s, mix(-0.95 - 0.08 * s, -1.75, w));
			elbow = vec2(-0.3, mix(-0.3, -1.9, w));
			spread = vec2(0.6, 0.6 - 0.4 * w);
			swing = 0.45 * w;
			bend = -0.08;
			nod = -0.05 + 0.1 * w;
			lean = 0.02 * s;
		} else if (pose > 259.5) {
			// on one leg: the big toe goes slowly down to the water, hot!, a hop, a shake, and once more
			float t = pose - 260.0;
			float dip = smoothstep(0.05, 0.5, t) * (1.0 - smoothstep(0.52, 0.56, t));
			float ouch = smoothstep(0.52, 0.57, t) * (1.0 - smoothstep(0.82, 0.95, t));
			float shake = ouch * sin(t * 160.0);
			hip = vec2(0.0, -0.62 * dip - 1.35 * ouch);
			knee = vec2(0.12 * dip, 0.2 * dip + 1.25 * ouch + 0.2 * shake);
			arm = vec2(-0.25 * dip, -0.25 * dip) - vec2(0.5 * ouch);
			spread = vec2(0.15 + 0.85 * dip + 0.9 * ouch + 0.12 * shake, 0.15 + 0.85 * dip + 0.9 * ouch - 0.12 * shake);
			elbow = vec2(-0.2 - 0.5 * ouch);
			bend = 0.1 * dip - 0.12 * ouch;
			lean = -0.1 * dip - 0.07 * ouch;
			jump = 0.07 * ouch * abs(sin(t * 55.0));
			nod = 0.28 * dip - 0.15 * ouch;
		} else if (pose > 257.5) {
			// the thinnest stream: both hands at the jug, hardly breathing, and one foot slowly leaves the ground (PersonPose.pour)
			float t = pose - 258.0;
			float e = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.86, 0.97, t));
			float up = smoothstep(0.2, 0.75, t) * (1.0 - smoothstep(0.86, 0.93, t));
			arm = vec2(-1.0 - 0.5 * e);
			elbow = vec2(-0.75 + 0.25 * e);
			grip = 0.5;
			bend = 0.1 + 0.16 * e;
			nod = 0.1 + 0.12 * e;
			turned = 0.02 * sin(t * 160.0) * e;
			hip = vec2(0.0, 0.42 * up);
			knee = vec2(0.0, 0.55 * up);
			lean = 0.05 * up * sin(t * 50.0);
		} else if (pose > 255.5) {
			// long strokes of a brush along the flank of a horse, the other hand on its back; now and then a pat
			float t = fract(pose);
			float s = sin(t * TAU * 3.0);
			float pat = smoothstep(0.76, 0.82, t) * (1.0 - smoothstep(0.96, 1.0, t));
			arm = vec2(-1.5 - 0.12 * pat * abs(sin(t * 60.0)), -1.18 + 0.22 * cos(t * TAU * 3.0) * (1.0 - pat));
			elbow = vec2(-0.12, -0.35);
			spread = vec2(0.12, 0.05 + 0.5 * s * (1.0 - pat));
			grip = 0.4;
			lean = 0.07 * s * (1.0 - pat);
			bend = 0.12;
			nod = 0.08 * (1.0 - pat);
		} else if (pose > 253.5) {
			// both hands on the lever of the bellows: high up, then down with all the weight (PersonPose.pump)
			float t = pose - 254.0;
			float d = smoothstep(0.05, 0.4, t) * (1.0 - smoothstep(0.5, 0.95, t));
			arm = vec2(mix(-1.95, -0.95, d));
			elbow = vec2(mix(-0.35, -0.5, d));
			grip = 0.5;
			bend = mix(-0.04, 0.34, d);
			nod = mix(-0.15, 0.05, d);
		} else if (pose > 251.5) {
			// bent over the hoof of a horse between the knees: a few small taps, then a look at what has become of it
			float t = pose - 252.0;
			float taps = 1.0 - smoothstep(0.62, 0.68, t);
			float s = taps * abs(sin(t / 0.62 * PI * 4.0));
			hip = vec2(-0.75, -0.6);
			knee = vec2(0.8, 0.75);
			bend = 0.85;
			arm = vec2(-0.55, -0.5 - 0.35 * s);
			elbow = vec2(-0.55, -0.6 - 0.65 * s);
			wrist = 1.3 - 0.4 * s;
			grip = 0.45;
			nod = 0.25 - 0.12 * (1.0 - taps);
			turned = 0.2 * (1.0 - taps) * sin(t * 30.0);
		} else if (pose > 249.5) {
			// on one knee before a fire with a slice on a long fork; then it is held up, looked at from both sides and blown at
			float t = pose - 250.0;
			float look = smoothstep(0.6, 0.68, t) * (1.0 - smoothstep(0.93, 1.0, t));
			hip = vec2(-1.5, 0.05);
			knee = vec2(1.5, 1.5);
			arm = vec2(-0.75 - 0.35 * look, -0.95 - 0.3 * look);
			elbow = vec2(-0.6 - 0.35 * look, -0.45 - 0.75 * look);
			grip = 0.55;
			bend = 0.2 - 0.12 * look + 0.04 * sin(t * 40.0) * (1.0 - look);
			nod = -0.05 - 0.12 * look;
			turned = -0.12 * (1.0 - look) + 0.25 * look * sin((t - 0.68) * 26.0);
		} else if (pose > 245.5) {
			// knees high in the tub, an arm around the other one, the free one in the air; both sway together
			bool left = pose > 247.5;
			float t = fract(pose);
			float s = sin(t * TAU);
			hip = vec2(-0.95) * vec2(max(s, 0.0), max(-s, 0.0));
			knee = vec2(1.45) * vec2(max(s, 0.0), max(-s, 0.0));
			vec2 near = vec2(-0.12, -0.1);
			vec2 far = vec2(-0.25 + 0.2 * s, -0.75);
			arm = left ? vec2(near.x, far.x) : vec2(far.x, near.x);
			elbow = left ? vec2(near.y, far.y) : vec2(far.y, near.y);
			spread = left ? vec2(1.5, 0.75 + 0.2 * s) : vec2(0.75 - 0.2 * s, 1.5);
			lean = 0.06 * s;
			jump = 0.03 * abs(s);
			nod = -0.06 + 0.08 * cos(t * TAU * 2.0);
		} else if (pose > 243.5) {
			// a grape goes to the mouth; then both hands are behind the back and the sky is very interesting
			float t = pose - 244.0;
			float up = smoothstep(0.04, 0.16, t) * (1.0 - smoothstep(0.3, 0.38, t));
			float who = smoothstep(0.36, 0.46, t) * (1.0 - smoothstep(0.9, 0.99, t));
			arm = mix(vec2(-0.15, -0.15 - 1.45 * up), vec2(0.45), who);
			elbow = mix(vec2(-0.3, -0.3 - 1.65 * up), vec2(-0.55), who);
			swing = 0.45 * up;
			grip = 0.3 * who;
			nod = -0.14 * up - 0.3 * who;
			turned = who * 0.75 * sin((t - 0.4) * 14.0);
			bend = -0.05 * who;
			lean = 0.05 * who * sin(t * 40.0);
		} else if (pose > 241.5) {
			// a boot stuck in tar: both hands at the knee, one more pull, and off it comes; then a look at the sole (TarWork.sole)
			float t = pose - 242.0;
			float tug = smoothstep(0.08, 0.3, t) * (0.55 + 0.2 * sin(t * 40.0)) + 0.45 * smoothstep(0.5, 0.62, t);
			float free = smoothstep(0.62, 0.68, t) * (1.0 - smoothstep(0.92, 1.0, t));
			float hold = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.62, 0.68, t));
			float up = max(tug * (1.0 - smoothstep(0.7, 0.78, t)), 1.15 * free);
			hip = vec2(-0.95 * up, 0.12 * hold);
			knee = vec2(1.25 * up, 0.05);
			arm = mix(vec2(0.05), vec2(-0.85 - 0.35 * up), hold) + vec2(-0.5, 0.2) * free;
			elbow = mix(vec2(-0.2), vec2(-0.35), hold) + vec2(-0.6, 0.0) * free;
			grip = 0.5 * hold;
			spread = vec2(0.06 + 0.9 * free * abs(sin(t * 38.0)), 0.06 + 1.1 * free);
			bend = 0.4 * hold - 0.3 * tug * hold + 0.12 * free;
			lean = 0.12 * free * sin(t * 38.0);
			nod = 0.35 * free;
		} else if (pose > 239.5) {
			// bent to the turf, a hand behind the ear; now and then a satisfied nod
			float t = pose - 240.0;
			float e = smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.7, 0.8, t));
			float yes = smoothstep(0.78, 0.84, t) * (1.0 - smoothstep(0.96, 1.0, t));
			bend = 0.55 * e;
			lean = 0.18 * e;
			turned = 0.9 * e;
			nod = 0.1 * e + yes * (0.12 + 0.14 * sin(t * 90.0));
			arm = vec2(-1.0 * e, -1.9 * e - 0.5 * yes);
			elbow = vec2(-0.25 * e - 0.15, -2.0 * e - 1.2 * yes - 0.15);
			hip = vec2(-0.3, 0.15) * e;
			knee = vec2(0.35, 0.15) * e;
		} else if (pose > 237.5) {
			// holds it out in the left hand, the right one scratches the head; the head tilts until the jug looks straight
			float t = pose - 238.0;
			float e = smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.92, 1.0, t));
			float over = sin(t * TAU);
			arm = vec2(-1.0 - 0.1 * over, -2.15 * e);
			elbow = vec2(-0.55, -0.15 - 1.75 * e);
			spread = vec2(0.02, 0.1);
			swing = (0.2 + 0.12 * sin(t * 70.0)) * e;
			lean = 0.13 * over;
			nod = 0.05 * over;
			turned = 0.2;
			hip = vec2(-0.08, 0.08) * over;
		} else if (pose > 235.5) {
			// at the wheel: a foot kicks, the hands draw the clay up
			float t = pose - 236.0;
			float up = smoothstep(0.1, 0.75, t) * (1.0 - smoothstep(0.85, 1.0, t));
			feet_down = false;
			hip = vec2(-1.47, -1.4);
			knee = vec2(1.4, 1.15 + 0.28 * sin(t * TAU * 4.0));
			arm = vec2(-0.62 - 0.2 * up);
			elbow = vec2(-0.72 - 0.12 * up);
			grip = 0.5;
			bend = 0.26 - 0.08 * up;
			nod = 0.16;
		} else if (pose > 233.5) {
			// barefoot in the clay, high knees, hands on the hips
			float s = sin((pose - 234.0) * TAU);
			hip = vec2(-0.85) * vec2(max(s, 0.0), max(-s, 0.0));
			knee = vec2(1.35) * vec2(max(s, 0.0), max(-s, 0.0));
			arm = vec2(0.42);
			elbow = vec2(-1.5);
			grip = 0.75;
			spread = vec2(1.96);
			lean = 0.07 * s;
			nod = 0.08;
		} else if (pose > 231.5) {
			// arms along the yoke; short steps, so that nothing is spilled
			float t = pose - 232.0;
			float s = sin(t * TAU);
			float c = cos(t * TAU);
			hip = vec2(s, -s) * 0.42 - 0.05;
			knee = 0.12 + 0.8 * vec2(max(-c, 0.0), max(c, 0.0)) * (0.55 + 0.45 * vec2(s, -s));
			arm = vec2(0.32);
			elbow = vec2(-0.1);
			spread = vec2(1.42);
			bend = 0.08;
			nod = -0.04;
			lean = 0.03 * s;
		} else if (pose > 229.5) {
			// a pinch of salt goes to the mouth, a moment of hope, then the head shakes and the shoulders rise
			float t = pose - 230.0;
			float up = smoothstep(0.08, 0.2, t) * (1.0 - smoothstep(0.42, 0.5, t));
			float bad = smoothstep(0.42, 0.48, t) * (1.0 - smoothstep(0.84, 0.94, t));
			arm = mix(vec2(-0.05, -0.05 - 1.5 * up), vec2(-0.5), bad);
			elbow = mix(vec2(-0.2, -0.2 - 1.75 * up), vec2(-1.3), bad);
			swing = 0.5 * up;
			grip = 0.35 * bad;
			spread = vec2(0.06 + 0.3 * bad);
			nod = -0.16 * up * smoothstep(0.24, 0.3, t) + 0.26 * bad;
			turned = 0.55 * bad * sin(t * 62.0);
			lean = 0.05 * bad * sin(t * 90.0);
			bend = 0.2 * bad;
			knee = vec2(0.35) * bad;
			hip = vec2(-0.2) * bad;
		} else if (pose > 227.5) {
			// round and round, the whole body helps
			float t = (pose - 228.0) * TAU;
			float s = sin(t);
			float c = cos(t);
			arm = vec2(-1.1 - 0.42 * c);
			elbow = vec2(-0.55 + 0.4 * s);
			grip = 0.55;
			bend = 0.24 - 0.13 * c;
			nod = -0.1;
			hip = vec2(-0.45, 0.28) - 0.05 * s;
			knee = vec2(0.45 - 0.08 * c, 0.12);
		} else if (pose > 225.5) {
			// a pig on a leash pulls ahead: walks leaning back, the right arm stretched out, a basket on the left one
			float t = fract(pose);
			float s = sin(t * TAU);
			float c = cos(t * TAU);
			float goes = t > 0.0001 ? 1.0 : 0.0;
			hip = (vec2(s, -s) * 0.5 - 0.1) * goes;
			knee = (0.12 + 0.95 * vec2(max(-c, 0.0), max(c, 0.0)) * (0.55 + 0.45 * vec2(s, -s))) * goes;
			arm = vec2(-0.35, -1.05 + 0.05 * s);
			elbow = vec2(-1.2, -0.25);
			bend = -0.09 - 0.03 * sin(TIME * 2.3 + seed * 40.0);
		} else if (pose > 219.5) {
			// the harbour master
			float t = fract(pose);
			if (pose < 221.5) {
				// letters one after another, then a step back to look at them
				float w = 1.0 - smoothstep(0.8, 0.88, t) * (1.0 - smoothstep(0.94, 1.0, t));
				float s = sin(t * TAU * 6.0);
				arm = vec2(-0.2, -1.62 + 0.1 * s + 0.35 * t) * vec2(1.0, w);
				elbow = vec2(-0.5, -0.45 - 0.16 * s) * vec2(1.0, w);
				spread = vec2(0.05, 0.3 - 0.45 * t) * w;
				lean = 0.05 * (t - 0.4) * w;
				nod = -0.1 * w;
			} else if (pose < 223.5) {
				// up to the brim, stays, and a small bow
				float up = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.8, 1.0, t));
				arm = vec2(0.0, -1.95) * up;
				elbow = vec2(0.0, -1.35) * up;
				spread = vec2(0.0, 0.3) * up;
				bend = 0.16 * smoothstep(0.35, 0.5, t) * (1.0 - smoothstep(0.62, 0.8, t));
				nod = 0.1 * up;
			} else {
				// a book in the left hand, the other one writes; now and then a look at the ship
				float s = sin(t * TAU * 5.0);
				float look = smoothstep(0.7, 0.78, t) * (1.0 - smoothstep(0.92, 1.0, t));
				arm = vec2(-0.55, -0.72 + 0.05 * s);
				elbow = vec2(-1.3, -1.15 - 0.08 * s);
				spread = vec2(-0.12, -0.18);
				nod = 0.34 * (1.0 - look) - 0.08 * look;
				bend = 0.05;
			}
		} else if (pose > 211.5) {
			// at the fish market
			float t = fract(pose);
			if (pose < 213.5) {
				// one hand after the other goes down to the boards
				float s = sin(t * TAU);
				bend = 0.27;
				arm = vec2(-0.95 - 0.3 * s, -0.95 + 0.3 * s);
				elbow = vec2(-0.45 + 0.25 * s, -0.45 - 0.25 * s);
				twist = 0.12 * s;
				nod = 0.2;
				lean = 0.03 * s;
			} else if (pose < 215.5) {
				// a hand beside the mouth, the other high up
				float up = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.86, 1.0, t));
				arm = vec2(-1.75, -2.65 + 0.12 * sin(t * 34.0)) * up;
				elbow = vec2(-1.75, -0.25 - 0.3 * sin(t * 34.0)) * up;
				spread = vec2(0.12, 0.3 + 0.22 * sin(t * 34.0)) * up;
				bend = -0.09 * up;
				nod = -0.16 * up;
				twist = 0.25 * sin(t * TAU) * up;
			} else if (pose < 217.5) {
				// both arms: away with you!
				float s = sin(t * TAU);
				arm = vec2(-2.2 - 0.5 * s, -2.2 + 0.5 * s);
				elbow = vec2(-0.5 + 0.3 * s, -0.5 - 0.3 * s);
				spread = vec2(0.35, 0.35);
				bend = 0.1 + 0.05 * abs(s);
				twist = 0.3 * s;
				lean = 0.08 * s;
				nod = -0.12;
			} else {
				// that one there, no, the one beside it
				float up = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.82, 1.0, t));
				arm = vec2(-0.35, -1.1) * up;
				elbow = vec2(-0.9, -0.15) * up;
				twist = (0.12 - 0.3 * smoothstep(0.45, 0.6, t)) * up;
				bend = 0.16 * up;
				nod = 0.18 * up;
			}
		} else if (pose > 209.5) {
			// leans on the mop: a long stroke away from the body and back, now and then a short one
			float t = pose - 210.0;
			float s = sin(t * TAU);
			bend = 0.36 + 0.1 * s;
			arm = vec2(-0.95 - 0.28 * s, -0.6 - 0.28 * s);
			elbow = vec2(-0.35 + 0.18 * s, -0.7 + 0.22 * s);
			grip = 0.35;
			swing = 0.2;
			wrist = 1.75 + 0.02 * s;
			twist = 0.1 * s;
			hip = vec2(-0.42 - 0.05 * s, 0.25);
			knee = vec2(0.45 + 0.1 * s, 0.12);
			nod = 0.02;
		} else if (pose > 207.5) {
			// the pole goes up to the lamp, stays there until the wick burns, and comes down
			float t = pose - 208.0;
			float up = smoothstep(0.05, 0.3, t) * (1.0 - smoothstep(0.82, 1.0, t));
			float tip = up * sin(t * 26.0) * 0.03;
			arm = vec2(-0.9 * up, -1.35 * up);
			elbow = vec2(-0.15 - 0.95 * up, -0.15 - 0.3 * up);
			grip = 0.3 * up;
			wrist = 1.98 * up + tip;
			bend = -0.05 * up;
			nod = -0.38 * up;
			hip = vec2(-0.12, 0.1) * up;
		} else if (pose > 195.5) {
			// at the inn
			float t = fract(pose);
			if (pose < 197.0) {
				// a move, then the chin in the hand, then the head is scratched
				feet_down = false;
				hip = vec2(-1.47);
				knee = vec2(1.3);
				float reach = smoothstep(0.04, 0.1, t) * (1.0 - smoothstep(0.17, 0.24, t));
				float think = smoothstep(0.26, 0.34, t) * (1.0 - smoothstep(0.62, 0.68, t));
				float scratch = smoothstep(0.7, 0.76, t) * (1.0 - smoothstep(0.92, 0.98, t));
				arm = vec2(-0.75, -0.7 - 0.6 * reach - 0.35 * think - 1.75 * scratch);
				elbow = vec2(-0.75, -0.8 + 0.55 * reach - 1.35 * think - 1.25 * scratch);
				swing = 0.25 * reach + 0.5 * think + 0.3 * scratch;
				spread = vec2(0.08, 0.08 + 0.25 * scratch);
				elbow.y += 0.16 * sin(TIME * 13.0) * scratch;
				grip = 0.25 * (1.0 - scratch);
				bend = 0.06 + 0.16 * reach + 0.06 * think;
				nod = 0.16 + 0.04 * sin(TIME * 0.8 + seed * 40.0) - 0.1 * scratch;
				turned = 0.12 * scratch * sin(TIME * 1.7);
			} else if (pose < 199.0) {
				// back with the ball, a long step, and it rolls
				float back = smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.26, 0.38, t));
				float go = smoothstep(0.26, 0.4, t);
				float stand = smoothstep(0.62, 0.9, t);
				float low = go * (1.0 - stand);
				arm = vec2(0.35 * low - 0.3 * back, 1.1 * back - 1.45 * go * (1.0 - 0.55 * stand));
				elbow = vec2(-0.3, -0.12);
				spread = vec2(0.12 + 0.75 * low, 0.05);
				hip = vec2(-1.05, 0.55) * low;
				knee = vec2(1.15, 0.6) * low;
				bend = 0.25 * back + 0.62 * low + 0.12 * stand;
				nod = -0.3 * low - 0.05;
			} else if (pose < 200.995) {
				// all nine!
				float up = sin(t * PI);
				jump = 0.24 * up;
				arm = vec2(-2.6, -2.8) + 0.25 * sin(t * TAU);
				elbow = vec2(-0.3);
				spread = vec2(0.35);
				hip = vec2(-0.45, 0.1) * up;
				knee = vec2(0.8, 0.5) * up;
				nod = -0.2;
			} else if (pose < 201.998) {
				// one pin still stands: both hands to the head, then they fall
				t = clamp(pose - 201.0, 0.0, 1.0);
				float head_ = smoothstep(0.02, 0.12, t) * (1.0 - smoothstep(0.5, 0.62, t));
				float sad = smoothstep(0.5, 0.65, t) * (1.0 - smoothstep(0.93, 1.0, t));
				arm = vec2(-2.35 * head_ + 0.05 * sad);
				elbow = vec2(-0.15 - 1.75 * head_);
				grip = 0.35 * head_;
				spread = vec2(0.06 + 0.2 * head_);
				bend = 0.05 * head_ + 0.22 * sad;
				nod = -0.12 * head_ + 0.42 * sad;
				turned = 0.25 * sad * sin(t * 26.0);
			} else if (pose < 203.5) {
				// asleep: the head sinks aside, the belly goes up and down under the hands
				feet_down = false;
				float breath = 0.5 - 0.5 * cos(t * TAU);
				hip = vec2(-1.35, -1.42);
				knee = vec2(0.95, 1.05);
				arm = vec2(-0.5 - 0.06 * breath);
				elbow = vec2(-1.05);
				grip = 0.75;
				bend = -0.14 - 0.03 * breath;
				nod = 0.38 - 0.1 * breath;
				lean = 0.07;
			} else if (pose < 205.5) {
				// on both knees; one more mug goes on top, very slowly
				float put = smoothstep(0.1, 0.45, t) * (1.0 - smoothstep(0.8, 1.0, t));
				hip = vec2(-0.55);
				knee = vec2(2.1);
				arm = vec2(-0.75, -0.7 - 0.55 * put);
				elbow = vec2(-0.7, -0.75 + 0.35 * put);
				grip = 0.3 + 0.25 * put;
				bend = 0.1 + 0.12 * put;
				nod = 0.12 - 0.16 * put;
			} else {
				// a clay mug, nearly as big as the head
				float lift = smoothstep(0.1, 0.3, t) * (1.0 - smoothstep(0.6, 0.8, t));
				arm = vec2(-0.7, -0.7 - 0.35 * lift);
				elbow = vec2(-0.9, -0.85 - 1.05 * lift);
				swing = 0.55 * lift;
				wrist = 1.5 + 0.5 * lift;
				grip = 0.3;
				nod = -0.22 * lift;
				lean = 0.03 * sin(TIME * 1.1 + seed * 40.0);
			}
		} else if (pose > 185.5) {
			// at the tavern
			float t = fract(pose);
			if (pose < 191.0) {
				feet_down = false;
				hip = vec2(-1.47);
				knee = vec2(1.3);
			}
			if (pose < 187.0) {
				// the fiddle, on a stool; one foot beats time
				float s = sin(t * TAU);
				arm = vec2(-1.5, -1.0);
				elbow = vec2(-0.15, -1.15 + 0.35 * s);
				swing = 0.75 + 0.3 * s;
				wrist = 1.2;
				spread = vec2(0.12, 0.35);
				lean = 0.06 * s;
				nod = 0.1 + 0.05 * s;
				knee.y = 1.3 - 0.22 * max(cos(t * 2.0 * TAU), 0.0);
			} else if (pose < 189.0) {
				// a story: the fish was this big. No, this big!
				float first = smoothstep(0.05, 0.18, t);
				float wide = smoothstep(0.45, 0.6, t) * (1.0 - smoothstep(0.92, 1.0, t));
				arm = vec2(-1.05 * first - 0.2 * wide + 0.06 * sin(t * 40.0) * first);
				elbow = vec2(-0.85 + 0.6 * wide);
				spread = vec2(0.08 + 0.12 * first + 0.95 * wide);
				grip = 0.25 * first * (1.0 - wide);
				bend = 0.1 * first - 0.14 * wide;
				nod = 0.08 * sin(t * 31.0) - 0.1 * wide;
				turned = 0.3 * sin(t * TAU);
			} else if (pose < 191.0) {
				// the mug out to the middle, a clink, and a long sip
				float out_ = smoothstep(0.04, 0.2, t) * (1.0 - smoothstep(0.42, 0.52, t));
				float hit = exp(-abs(t - 0.3) * 40.0);
				float sip = smoothstep(0.46, 0.6, t) * (1.0 - smoothstep(0.86, 1.0, t));
				arm = vec2(-0.7, -0.7 - 0.85 * out_ - 0.35 * sip);
				elbow = vec2(-0.8, -0.85 + 0.7 * out_ - 1.05 * sip);
				swing = 0.12 * out_ + 0.55 * sip;
				wrist = 1.5 + 0.1 * out_ + 0.5 * sip;
				grip = 0.3 * (1.0 - out_);
				bend = 0.06 + 0.2 * out_ + 0.05 * hit;
				nod = -0.12 * out_ - 0.22 * sip;
			} else if (pose < 193.0) {
				// two dance, their hands in each other's
				float s = sin(t * TAU);
				hip = vec2(-max(s, 0.0), -max(-s, 0.0)) * 0.6 + 0.05;
				knee = vec2(max(s, 0.0), max(-s, 0.0)) * 0.9 + 0.05;
				arm = vec2(-1.2) + vec2(0.18, -0.18) * s;
				elbow = vec2(-0.45);
				spread = vec2(0.3);
				lean = 0.09 * s;
				nod = -0.1;
				turned = 0.12 * s;
			} else {
				// draws beer: one hand on the tap, the mug under it, then lifts it and looks how the foam stands
				float up = smoothstep(0.66, 0.78, t) * (1.0 - smoothstep(0.93, 1.0, t));
				bend = 0.5 - 0.42 * up;
				hip = vec2(-0.5, -0.2) * (1.0 - up);
				knee = vec2(0.6, 0.45) * (1.0 - up);
				arm = vec2(-0.95 + 0.6 * up, -0.72 - 0.75 * up);
				elbow = vec2(-0.55, -0.4 - 0.75 * up);
				wrist = 1.0 + 1.1 * up;
				grip = 0.3;
				nod = 0.1 - 0.2 * up;
			}
		} else if (pose > 177.5) {
			float t = fract(pose);
			if (pose < 179.0) {
				// bent low over a barrel, short steps, one hand after the other
				float s = sin(t * TAU);
				hip = vec2(s, -s) * 0.38 - 0.42;
				knee = 0.5 + 0.55 * vec2(max(-cos(t * TAU), 0.0), max(cos(t * TAU), 0.0));
				bend = 0.72;
				arm = vec2(-0.95) + vec2(0.24, -0.24) * s;
				elbow = vec2(-0.12) + vec2(-0.2, 0.2) * s;
				grip = 0.12;
				nod = -0.42;
			} else if (pose < 181.0) {
				// dips the ladle, sips, thinks very hard, nods
				float dip = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.14, 0.24, t));
				float sip = smoothstep(0.22, 0.36, t) * (1.0 - smoothstep(0.52, 0.62, t));
				float think = smoothstep(0.52, 0.62, t) * (1.0 - smoothstep(0.92, 1.0, t));
				arm = vec2(0.42, -0.7 - 0.3 * sip - 0.12 * think);
				elbow = vec2(-1.5, -0.75 - 0.6 * sip);
				spread = vec2(1.96, 0.08);
				grip = 0.75;
				wrist = 1.35 - 1.05 * sip - 0.3 * dip;
				bend = 0.05 + 0.32 * dip - 0.07 * sip;
				nod = 0.1 * dip - 0.2 * sip + think * (0.1 + 0.16 * smoothstep(0.76, 0.8, t) * abs(sin((t - 0.76) * 26.0)));
				lean = 0.06 * think;
				turned = 0.16 * think * sin(t * 20.0) * (1.0 - smoothstep(0.7, 0.76, t));
			} else if (pose < 183.0) {
				// walks and pushes a bar before the chest
				float s = sin(t * TAU);
				float c = cos(t * TAU);
				hip = vec2(s, -s) * 0.5 - 0.12;
				knee = 0.18 + 0.75 * vec2(max(-c, 0.0), max(c, 0.0));
				bend = 0.3;
				arm = vec2(-1.55);
				elbow = vec2(-0.12);
				grip = 0.12;
				nod = -0.2;
			} else {
				// stands and pushes a bar to and fro
				float s = sin(t * TAU);
				hip = vec2(-0.42 - 0.1 * s, 0.42 + 0.05 * s);
				knee = vec2(0.42 + 0.1 * s, 0.1);
				bend = 0.2 + 0.12 * s;
				arm = vec2(-1.35 - 0.1 * s);
				elbow = vec2(-0.5 + 0.42 * s);
				grip = 0.12;
				nod = -0.12;
			}
		} else if (pose > 175.5) {
			// one foot a step higher; one hand picks, then puts it into the bag
			float s = sin((pose - 176.0) * TAU);
			float put = smoothstep(0.1, 0.8, s);
			arm = vec2(-1.9, -2.45 + 1.75 * put);
			elbow = vec2(-0.75, -0.35 - 0.95 * put);
			spread = vec2(0.02, -0.12 * (1.0 - put));
			swing = 0.55 * put;
			hip = vec2(-0.85, -0.05);
			knee = vec2(1.0, 0.05);
			bend = 0.1;
			nod = -0.34 + 0.45 * put;
			turned = 0.15 * s;
		} else if (pose > 173.5) {
			// snip, snip, and a look at it
			float t = pose - 174.0;
			float work = 1.0 - smoothstep(0.62, 0.72, t) * (1.0 - smoothstep(0.9, 1.0, t));
			arm = vec2(-1.75, -1.55) + vec2(0.55, 0.6) * (1.0 - work);
			elbow = vec2(-0.45, -0.5 + 0.1 * sin(t * 50.0) * work);
			grip = 0.25;
			wrist = 1.45;
			roll = 0.4 * sin(t * 50.0) * work;
			bend = 0.06 - 0.1 * (1.0 - work);
			nod = -0.22;
			lean = 0.05 * (1.0 - work);
			hip = vec2(-0.2, 0.15);
			knee = vec2(0.2, 0.05);
		} else if (pose > 171.5) {
			// stiff legs, arms out for the balance; the same angle of the legs is in PersonPose.stilt
			float s = sin((pose - 172.0) * TAU);
			feet_down = false;
			hip = vec2(s, -s) * 0.3;
			arm = vec2(-0.25) + vec2(-s, s) * 0.25;
			elbow = vec2(-0.5);
			spread = vec2(0.75 + 0.2 * s, 0.75 - 0.2 * s);
			lean = 0.06 * s;
			nod = 0.15;
		} else if (pose > 169.5) {
			float s = sin((pose - 170.0) * TAU);
			feet_down = false;
			arm = vec2(-2.2) + vec2(0.18, -0.18) * s;
			elbow = vec2(-0.5) + vec2(-0.3, 0.3) * s;
			grip = 0.45;
			bend = 0.04;
			lean = 0.035 * sin(TIME * 1.7 + seed * 40.0);
			nod = -0.3;
		}
	} else if (pose < 63.5) {
		if (pose < 2.5) {
			float a = (pose - 1.0) * TAU;
			float s = sin(a);
			float c = cos(a);
			hip = vec2(s, -s) * 0.56 - 0.06;
			// the foot behind is lifted while the leg swings forwards
			knee = 0.12 + 0.95 * vec2(max(-c, 0.0), max(c, 0.0)) * (0.55 + 0.45 * vec2(s, -s));
			arm = vec2(-s, s) * 0.5;
			elbow = vec2(-0.35) + vec2(min(-s, 0.0), min(s, 0.0)) * 0.35;
			twist = 0.12 * s;
			bend = 0.06;
		} else if (pose < 4.5) {
			// chopping: slowly up over the shoulder, quickly down
			float t = pose - 3.0;
			float lift = t < 0.65 ? smoothstep(0.0, 0.65, t) : 1.0 - smoothstep(0.65, 0.8, t);
			float hit = 1.0 - lift;
			arm = vec2(-0.75 - 1.75 * lift);
			elbow = vec2(-0.25 - 0.95 * lift);
			wrist = 0.95 - 0.75 * lift;
			grip = 0.85;
			bend = 0.42 * hit - 0.12 * lift;
			twist = 0.4 * lift - 0.1;
			nod = -0.2 * hit;
			hip = vec2(-0.45, 0.3) * (0.4 + 0.6 * hit);
			knee = vec2(0.5, 0.12) * (0.4 + 0.6 * hit);
		} else if (pose < 8.5) {
			bool with_saw = pose < 6.5;
			float s = sin((pose - (with_saw ? 5.0 : 7.0)) * TAU) * (with_saw ? 1.0 : -1.0);  // one pulls while the other pushes
			arm = vec2(-1.15 - 0.22 * s);
			elbow = vec2(-0.5 + 0.4 * s);
			grip = 0.8;
			bend = 0.16 + 0.14 * s;
			nod = -0.05;
			hip = vec2(-0.5, 0.3);
			knee = vec2(0.45, 0.15);
			slide = s * 0.18;
		} else if (pose < 10.5) {
			float s = sin((pose - 9.0) * TAU);
			arm = vec2(-0.55) + vec2(0.16, -0.16) * s;
			elbow = vec2(-0.75) + vec2(0.22, -0.22) * s;
			grip = 0.35;
			bend = 0.2 + 0.04 * sin((pose - 9.0) * TAU * 2.0);
			twist = 0.08 * s;
			nod = 0.12;
		} else if (pose < 12.5 || (pose > 18.5 && pose < 20.5)) {
			bool rowing = pose > 18.5;
			feet_down = false;
			hip = vec2(-1.47);
			knee = vec2(rowing ? 0.35 : 1.3);
			if (rowing) {
				// leans forwards with the arms out, then pulls
				float s = sin((pose - 19.0) * TAU);
				bend = 0.1 + 0.34 * s;
				arm = vec2(-0.85 - 0.4 * s);
				elbow = vec2(-0.75 + 0.6 * s);
				nod = -0.2 * s;
				spread = vec2(0.15);
			} else {
				float t = TIME * 0.8 + seed * 40.0;
				arm = vec2(-0.45);
				elbow = vec2(-0.85);
				grip = 0.75;
				bend = 0.05 + 0.015 * sin(t);
				nod = 0.06 * sin(t * 0.5);
			}
		} else if (pose < 14.5) {
			// the hoe (or pickaxe) goes up and into the ground
			float t = pose - 13.0;
			float lift = t < 0.6 ? smoothstep(0.0, 0.6, t) : 1.0 - smoothstep(0.6, 0.78, t);
			arm = vec2(-0.7 - 1.1 * lift);
			elbow = vec2(-0.25 - 0.55 * lift);
			wrist = 1.05 - 0.75 * lift;
			grip = 0.8;
			bend = 0.46 - 0.42 * lift;
			nod = -0.15 + 0.1 * lift;
			hip = vec2(-0.5, 0.3);
			knee = vec2(0.5, 0.15);
		} else if (pose < 16.5) {
			float a = (pose - 15.0) * TAU;
			float s = sin(a);
			float c = cos(a);
			if (pose > 15.001) {
				hip = vec2(s, -s) * 0.45 - 0.08;
				knee = 0.15 + 0.8 * vec2(max(-c, 0.0), max(c, 0.0));
			}
			arm = vec2(-0.5);
			elbow = vec2(-1.05);
			grip = 0.25;
			bend = -0.06;
		} else if (pose < 18.5) {
			arm = vec2(0.0, -2.8);
			spread.y = -0.4;  // a raised arm turns the other way
			elbow = vec2(-0.15, -0.35 + 0.45 * sin((pose - 17.0) * TAU));
			lean = 0.05 * sin((pose - 17.0) * TAU);
			nod = -0.1;
		} else if (pose < 22.5) {
			// the same numbers are in CitizensView._hands
			bend = 0.5 + 0.5 * cos((pose - 21.0) * TAU);
			arm = vec2(-0.75);
			elbow = vec2(-0.55 + 0.35 * bend);
			grip = 0.4;
			hip = vec2(-0.55 * bend);
			knee = vec2(1.0 * bend);
		} else if (pose < 23.5) {
			elbow = vec2(0.0);
		} else if (pose < 25.5) {
			// winds up to the right, then the axe goes round into the trunk (the hit is at 0.8 as in chopping)
			float t = pose - 24.0;
			float wind = t < 0.62 ? smoothstep(0.0, 0.62, t) : 1.0 - smoothstep(0.65, 0.8, t);
			arm = vec2(-1.05 - 0.25 * wind);
			elbow = vec2(-0.3 - 0.35 * wind);
			grip = 0.8;
			wrist = 1.3 + 0.1 * wind;
			roll = -1.57;
			twist = 1.25 * wind - 0.12;
			bend = 0.2 - 0.1 * wind;
			nod = -0.05;
			hip = vec2(-0.4, 0.3);
			knee = vec2(0.4, 0.15);
		} else if (pose < 27.5) {
			// pushes the dough away with both hands and pulls it back
			float s = sin((pose - 26.0) * TAU);
			bend = 0.3 + 0.14 * s;
			arm = vec2(-0.7 - 0.12 * s);
			elbow = vec2(-0.6 + 0.35 * s);
			grip = 0.55;
			nod = 0.1;
			hip = vec2(-0.2, 0.25);
			knee = vec2(0.25, 0.1);
		} else if (pose < 29.5) {
			// the same numbers are in Bakery.hands
			float r = clamp((pose - 28.0) / 0.9, 0.0, 1.0);
			arm = vec2(-0.45 - 0.75 * r);
			elbow = vec2(-0.95 + 0.65 * r);
			bend = 0.05 + 0.25 * r;
			grip = 0.5;
			hip = vec2(-0.45, 0.3) * r;
			knee = vec2(0.4, 0.12) * r;
		} else if (pose < 31.5) {
			// winds up to the right, then the blade goes low through the grain to the left (from 0.5 to 0.8)
			float t = pose - 30.0;
			float wind = t < 0.42 ? smoothstep(0.0, 0.42, t) : 1.0 - smoothstep(0.48, 0.8, t);
			arm = vec2(-0.62);
			elbow = vec2(-0.32);
			grip = 0.7;
			wrist = 1.14 - 0.1 * wind;
			bend = 0.24;
			twist = 1.35 * wind - 0.55;
			nod = -0.05;
			hip = vec2(-0.3, 0.25);
			knee = vec2(0.32, 0.12);
		} else if (pose < 33.5) {
			// walks, takes seed from the bag and throws it in a wide bow (from 0.5 to 0.75)
			float a = (pose - 32.0) * TAU;
			float s = sin(a);
			float c = cos(a);
			hip = vec2(s, -s) * 0.42 - 0.04;
			knee = 0.12 + 0.75 * vec2(max(-c, 0.0), max(c, 0.0));
			float t = pose - 32.0;
			float out_ = t < 0.75 ? smoothstep(0.48, 0.75, t) : 1.0 - smoothstep(0.8, 1.0, t);
			arm = vec2(-0.3, -0.5 - 0.65 * out_);
			elbow = vec2(-1.05, -0.95 + 0.75 * out_);
			swing = 0.95 - 1.75 * out_;
			grip = 0.0;
			spread = vec2(0.1, 0.0);
			twist = -0.3 * out_ + 0.12;
			bend = 0.05;
		} else if (pose < 35.5) {
			// over the shoulder and straight into the rock ahead
			float t = pose - 34.0;
			float lift = t < 0.65 ? smoothstep(0.0, 0.65, t) : 1.0 - smoothstep(0.65, 0.8, t);
			arm = vec2(-1.0 - 1.45 * lift);
			elbow = vec2(-0.25 - 0.85 * lift);
			wrist = 1.05 - 0.7 * lift;
			grip = 0.8;
			bend = 0.22 - 0.3 * lift;
			twist = 0.3 * lift - 0.08;
			nod = -0.1;
			hip = vec2(-0.45, 0.3);
			knee = vec2(0.42, 0.12);
		} else if (pose < 37.5) {
			// leans on the bar with all the weight, once in every heave
			float push = smoothstep(0.25, 0.8, pose - 36.0);
			arm = vec2(-1.25 + 0.4 * push);
			elbow = vec2(-0.35 - 0.1 * push);
			wrist = 0.75;
			grip = 0.8;
			bend = 0.12 + 0.3 * push;
			nod = -0.15;
			hip = vec2(-0.5, 0.35);
			knee = vec2(0.5, 0.1);
		} else if (pose < 39.5) {
			float t = pose - 38.0;
			float lift = t < 0.6 ? smoothstep(0.0, 0.6, t) : 1.0 - smoothstep(0.62, 0.79, t);
			arm = vec2(-0.72, -0.72 - 0.35 * lift);
			elbow = vec2(-0.55, -0.75 - 0.7 * lift);
			wrist = 1.45 - 0.35 * lift;
			grip = 0.5;
			bend = 0.26;
			nod = 0.12;
			hip = vec2(-0.2, 0.2);
			knee = vec2(0.2, 0.08);
		} else if (pose < 41.5) {
			// a big mallet against the hull ahead: back over the shoulder, then forwards at the height of the chest
			float t = pose - 40.0;
			float lift = t < 0.6 ? smoothstep(0.0, 0.6, t) : 1.0 - smoothstep(0.62, 0.79, t);
			arm = vec2(-1.25, -1.3 - 0.55 * lift);
			elbow = vec2(-0.35, -0.3 - 1.25 * lift);
			wrist = 0.75 - 0.35 * lift;
			grip = 0.2;
			twist = -0.35 * lift + 0.1;
			bend = 0.1 - 0.12 * lift;
			hip = vec2(-0.35, 0.25);
			knee = vec2(0.32, 0.1);
		} else if (pose < 43.5) {
			// the iron held in a seam ahead, quick taps on it
			float t = pose - 42.0;
			float lift = t < 0.6 ? smoothstep(0.0, 0.6, t) : 1.0 - smoothstep(0.62, 0.79, t);
			arm = vec2(-1.0, -0.95 - 0.3 * lift);
			elbow = vec2(-0.5, -0.75 - 0.75 * lift);
			wrist = 1.2 - 0.3 * lift;
			grip = 0.55;
			bend = 0.12;
			nod = 0.05;
			hip = vec2(-0.3, 0.2);
			knee = vec2(0.28, 0.08);
		} else if (pose < 45.5) {
			// the long brush goes up and down over the planks
			float s = sin((pose - 44.0) * TAU);
			arm = vec2(-1.0 - 0.3 * s, -0.75 - 0.35 * s);
			elbow = vec2(-0.45, -0.85 + 0.2 * s);
			wrist = 0.7 - 0.25 * s;
			grip = 0.5;
			bend = 0.14 - 0.08 * s;
			nod = -0.12 * s;
			hip = vec2(-0.35, 0.25);
			knee = vec2(0.35, 0.1);
		} else if (pose < 47.5) {
			// the adze between the feet, along the beam
			float t = pose - 46.0;
			float lift = t < 0.6 ? smoothstep(0.0, 0.6, t) : 1.0 - smoothstep(0.62, 0.79, t);
			arm = vec2(-0.55 - 0.75 * lift);
			elbow = vec2(-0.2 - 0.35 * lift);
			wrist = 0.85 - 0.45 * lift;
			grip = 0.8;
			bend = 0.62 - 0.22 * lift;
			nod = -0.2;
			hip = vec2(-0.25);
			knee = vec2(0.3);
		} else if (pose < 49.5) {
			// both hands go round with the cranks of the winch
			float a = (pose - 48.0) * TAU;
			arm = vec2(-0.75 - 0.3 * sin(a), -0.75 + 0.3 * sin(a));
			elbow = vec2(-0.5 - 0.35 * cos(a), -0.5 + 0.35 * cos(a));
			grip = 0.15;
			bend = 0.28 + 0.06 * sin(a * 2.0);
			twist = 0.12 * sin(a);
			nod = -0.1;
			hip = vec2(-0.45, 0.3);
			knee = vec2(0.45, 0.12);
		} else if (pose < 51.5) {
			// the sledgehammer swings low from the right against a prop
			float t = pose - 50.0;
			float wind = t < 0.62 ? smoothstep(0.0, 0.62, t) : 1.0 - smoothstep(0.65, 0.8, t);
			arm = vec2(-0.75 - 0.35 * wind);
			elbow = vec2(-0.25 - 0.3 * wind);
			grip = 0.8;
			wrist = 1.0 - 0.1 * wind;
			roll = -1.57;
			twist = 1.3 * wind - 0.15;
			bend = 0.34 - 0.2 * wind;
			hip = vec2(-0.45, 0.35);
			knee = vec2(0.5, 0.15);
		} else if (pose < 53.5) {
			// stirs the cauldron with a long pole
			float a = (pose - 52.0) * TAU;
			arm = vec2(-1.15 + 0.14 * sin(a));
			elbow = vec2(-0.65 - 0.2 * cos(a));
			wrist = 2.2 + 0.12 * cos(a);
			grip = 0.75;
			twist = 0.16 * cos(a);
			bend = 0.12 + 0.05 * sin(a);
			nod = 0.1;
		} else if (pose < 55.5) {
			// walks with a plank on the right shoulder, one hand on it
			float a = (pose - 54.0) * TAU;
			float s = sin(a);
			float c = cos(a);
			hip = vec2(s, -s) * 0.45 - 0.05;
			knee = 0.13 + 0.8 * vec2(max(-c, 0.0), max(c, 0.0));
			arm = vec2(-s * 0.4, -1.15);
			elbow = vec2(-0.35, -1.7);
			spread.y = 0.22;
			bend = 0.05;
		} else if (pose < 57.5) {
			// sneaks: bent low, one foot after the other, the bow ready
			float a = (pose - 56.0) * TAU;
			float s = sin(a);
			float c = cos(a);
			hip = vec2(s, -s) * 0.36 - 0.75;
			knee = 1.05 + 0.4 * vec2(max(-c, 0.0), max(c, 0.0));
			bend = 0.55;
			nod = -0.45;
			arm = vec2(-0.75, -0.55);
			elbow = vec2(-0.35, -1.0);
			grip = 0.2;
		} else if (pose < 59.5 || (pose > 61.5 && pose < 63.5)) {
			// with bow and arrow, on one knee (58) or standing (62): lifts it, then draws; .0 of the next number = just shot
			bool kneels = pose < 60.0;
			float d = pose - (kneels ? 58.0 : 62.0);
			float raise = d > 0.995 ? 1.0 : smoothstep(0.0, 0.4, d);
			float pull = d > 0.995 ? 0.0 : smoothstep(0.42, 0.98, d);
			arrow = pull * 0.3;
			arm = vec2(-0.7 - 0.85 * raise, -0.7 - 0.72 * raise + 0.12 * pull);
			elbow = vec2(-0.45 + 0.42 * raise, -0.75 - 0.15 * raise - 1.25 * pull);
			grip = 0.0;
			swing = 1.15 - 0.55 * pull;
			spread = vec2(0.0, 0.0);
			twist = -0.45 * raise;
			turned = 0.45 * raise;
			hip = kneels ? vec2(-1.5, 0.05) : vec2(-0.25, 0.22);
			knee = kneels ? vec2(1.5, 1.5) : vec2(0.12, 0.1);
			bend = 0.22 * (1.0 - raise);
			nod = 0.05;
		} else {
			// on both knees, busy with something on the ground
			float s = sin((pose - 60.0) * TAU);
			hip = vec2(-0.1);
			knee = vec2(1.62);
			bend = 0.62 + 0.05 * s;
			arm = vec2(-0.75) + vec2(0.16, -0.16) * s;
			elbow = vec2(-0.35) + vec2(0.2, -0.2) * s;
			grip = 0.35;
			nod = -0.2;
		}
	} else {
		if (pose > 163.5) {
			// behind a barrow: both hands low on its handles, leaning into it
			float s = sin((pose - 164.0) * TAU);
			hip = vec2(s, -s) * 0.5;
			knee = vec2(max(-s, 0.0), max(s, 0.0)) * 0.75;
			arm = vec2(-0.5);
			elbow = vec2(-0.34);
			bend = 0.2;
			nod = -0.12;
		} else if (pose > 161.5) {
			// the left hand holds the iron on the anvil with tongs, the right one lets the hammer fall on it
			float t = pose - 162.0;
			float lift = t < 0.55 ? smoothstep(0.0, 0.55, t) : 1.0 - smoothstep(0.56, 0.7, t);
			arm = vec2(-0.75, -0.62 - 1.25 * lift);
			elbow = vec2(-1.15, -0.7 - 0.85 * lift);
			wrist = 1.3 - 0.75 * lift;
			turned = 0.4;
			swing = 0.3;
			bend = 0.3 - 0.16 * lift;
			nod = 0.12;
			twist = -0.12 * lift;
			hip = vec2(-0.35, 0.22);
			knee = vec2(0.36, 0.1);
		} else if (pose > 159.5) {
			// braced against the rope: pulls, pulls harder, nothing moves
			float t = pose - 160.0;
			float s = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.62, 0.95, t));
			arm = vec2(-1.2);
			elbow = vec2(-0.2 - 0.4 * s);
			grip = 0.6;
			bend = -0.26 - 0.16 * s;
			nod = 0.14 + 0.1 * s;
			hip = vec2(-0.6, -0.12);
			knee = vec2(0.12, 0.3 + 0.15 * s);
		} else if (pose > 157.5) {
			// on a low stool, one hand after the other, the forehead near the warm flank
			float s = sin((pose - 158.0) * TAU);
			feet_down = false;
			hip = vec2(-1.35);
			knee = vec2(1.15);
			arm = vec2(-0.95) + vec2(0.09, -0.09) * s;
			elbow = vec2(-0.3) + vec2(-0.22, 0.22) * s;
			grip = 0.45;
			bend = 0.26;
			nod = 0.12;
			turned = 0.25;
		} else if (pose > 155.5) {
			// sits at the grindstone: the blade goes to and fro over it, one foot works the treadle
			float s = sin((pose - 156.0) * TAU);
			feet_down = false;
			hip = vec2(-1.45, -1.42 - 0.07 * s);
			knee = vec2(1.35, 1.1 + 0.16 * s);
			arm = vec2(-0.98) + vec2(0.05, -0.05) * s;
			elbow = vec2(-0.42) + vec2(0.1, -0.1) * s;
			grip = 0.05;
			swing = 0.18 * s;
			bend = 0.2;
			nod = 0.2;
		} else if (pose > 153.5) {
			float s = sin((pose - 154.0) * TAU);
			hip = vec2(s, -s) * 0.5;
			knee = vec2(max(-s, 0.0), max(s, 0.0)) * 0.75;
			arm = vec2(-0.35 * s, -2.75);
			elbow = vec2(-0.3, -1.15);
			swing = -0.12;
			bend = 0.2;
			lean = -0.05 + 0.03 * s;
			nod = -0.12;
		} else if (pose > 151.5) {
			// stands with the sack on the shoulder, tips it over the bin, shakes it, takes the next one
			float t = pose - 152.0;
			float tip = smoothstep(0.24, 0.42, t) * (1.0 - smoothstep(0.86, 0.92, t));
			float next = smoothstep(0.86, 0.92, t) * (1.0 - smoothstep(0.96, 1.0, t));
			float shake = tip * step(0.6, t) * sin(t * 150.0) * 0.05;
			arm = mix(vec2(-1.5, -2.75), vec2(-1.25), tip) + shake;
			elbow = mix(vec2(-1.3, -1.15), vec2(-0.35), tip);
			grip = 0.45 * tip;
			swing = -0.12 * (1.0 - tip);
			arm = mix(arm, vec2(-0.9), next);
			elbow = mix(elbow, vec2(-0.2), next);
			bend = 0.08 + 0.2 * tip + 0.6 * next;
			hip = vec2(-0.25, 0.2) * tip + vec2(-0.5) * next;
			knee = vec2(0.3, 0.05) * tip + vec2(0.7) * next;
			nod = 0.12 * tip;
		} else if (pose > 149.5) {
			// a hand goes slowly along the cat, again and again; the head bends down to it
			float s = sin((pose - 150.0) * TAU * 2.0);
			arm = vec2(-0.35, -1.05 - 0.22 * s);
			elbow = vec2(-1.1, -0.25 - 0.12 * s);
			swing = 0.32 + 0.22 * s;
			bend = 0.42;
			nod = 0.16 + 0.05 * s;
			hip = vec2(-0.4, -0.12);
			knee = vec2(0.6, 0.45);
			lean = 0.04;
		} else if (pose > 147.5) {
			// the same angles as PersonPose.pull
			float t = pose - 148.0;
			float down = smoothstep(0.25, 0.85, t) * (1.0 - smoothstep(0.9, 1.0, t));
			arm = vec2(-2.3, -2.55) + 1.35 * down;
			elbow = vec2(-0.35, -0.3) - 0.75 * down;
			grip = 0.55;
			bend = -0.12 + 0.3 * down;
			hip = vec2(-0.3, 0.25) - 0.25 * down;
			knee = vec2(0.25, 0.1) + 0.4 * down;
			nod = -0.35 + 0.3 * down;
		} else if (pose > 145.5) {
			// into the grain, up, over to the left side, and it runs off the shovel
			float t = pose - 146.0;
			float dig = smoothstep(0.02, 0.22, t) * (1.0 - smoothstep(0.32, 0.5, t));
			float toss = smoothstep(0.38, 0.56, t) * (1.0 - smoothstep(0.76, 0.98, t));
			arm = vec2(-0.95 - 0.12 * toss, -0.72 + 0.15 * dig - 0.2 * toss);
			elbow = vec2(-0.45 - 0.35 * toss, -0.75 + 0.35 * dig - 0.15 * toss);
			grip = 0.35;
			swing = 0.25;
			wrist = 1.1 - 0.35 * dig + 0.25 * toss;
			roll = 1.4 * smoothstep(0.5, 0.62, t) * (1.0 - smoothstep(0.76, 0.9, t));
			twist = 0.12 + 0.3 * toss;
			bend = 0.35 + 0.24 * dig - 0.15 * toss;
			hip = vec2(-0.45, 0.25);
			knee = vec2(0.5 + 0.2 * dig, 0.15);
			nod = 0.05;
		} else if (pose > 143.5) {
			float t = pose - 144.0;
			float tug = smoothstep(0.1, 0.18, t) * (0.75 + 0.25 * sin(t * 90.0));
			float f = smoothstep(0.42, 0.5, t);
			float show = smoothstep(0.66, 0.76, t);
			float kick = f * (1.0 - smoothstep(0.5, 0.62, t));
			bend = mix(0.95 - 0.75 * tug, -0.35 + 0.3 * show, f);
			arm = mix(vec2(-0.95), vec2(0.75, 0.75 - 2.4 * show) - vec2(1.6 * kick), f);
			elbow = mix(vec2(-0.1), vec2(-0.1, -0.1 - 0.75 * show), f);
			grip = 0.7 * (1.0 - f);
			spread = vec2(0.3 * f + 0.06, 0.06 + 0.2 * f);
			hip = mix(vec2(-0.75, -0.6), vec2(-1.35, -1.55) - vec2(0.5, 0.3) * kick, f);
			knee = mix(vec2(0.75, 0.6), vec2(0.5, 0.25), f);
			feet_down = f < 0.02;
			jump = -0.53 * f + 0.12 * f * (1.0 - f) * 4.0;
			nod = mix(-0.25, 0.1 - 0.2 * show, f);
		} else if (pose > 141.5) {
			float t = pose - 142.0;
			float up = smoothstep(0.62, 0.74, t);
			float tug = smoothstep(0.12, 0.2, t) * (0.6 + 0.4 * sin(t * 60.0)) * (1.0 - up);
			float down = 1.0 - smoothstep(0.9, 1.0, t);
			bend = mix(0.95 - 0.35 * tug, 0.05, up);
			arm = mix(vec2(-0.95), vec2(-0.5, -1.15 * down), up);
			elbow = mix(vec2(-0.1), vec2(-0.6, -0.75 * down - 0.1), up);
			grip = 0.7 * (1.0 - up);
			hip = vec2(-0.75, -0.6) * (1.0 - up);
			knee = vec2(0.75, 0.6) * (1.0 - up);
			nod = -0.25 * (1.0 - up) + 0.12 * up;
		} else if (pose > 139.5) {
			// the can goes slowly from side to side over the plants
			float s = sin((pose - 140.0) * TAU);
			arm = vec2(0.12, -0.85);
			elbow = vec2(-0.3, -0.55);
			wrist = 1.75;
			spread = vec2(0.22, 0.02);
			twist = 0.32 * s - 0.1;
			bend = 0.12;
			lean = 0.05;
			nod = 0.22;
			hip = vec2(-0.12, 0.1);
			knee = vec2(0.15, 0.05);
		} else if (pose > 137.5) {
			// digs a hole, takes a seedling from the box at the right, puts it in, presses the soil, wipes the forehead
			float t = pose - 138.0;
			float dig = 1.0 - smoothstep(0.26, 0.32, t);
			float take = smoothstep(0.28, 0.36, t) * (1.0 - smoothstep(0.4, 0.5, t));
			float pat = smoothstep(0.58, 0.64, t) * (1.0 - smoothstep(0.84, 0.88, t));
			float wipe = smoothstep(0.86, 0.91, t) * (1.0 - smoothstep(0.96, 1.0, t));
			float d = sin(t * 60.0);
			hip = vec2(-0.1);
			knee = vec2(1.62);
			bend = 0.66 - 0.18 * take - 0.5 * wipe;
			arm = vec2(-0.75, -0.8 + 0.18 * d * dig - 0.1 * take - 1.25 * wipe) + vec2(0.08 * sin(t * 80.0)) * pat;
			elbow = vec2(-0.35, -0.3 - 0.15 * d * dig - 1.6 * wipe);
			grip = 0.4 * (1.0 - take) * (1.0 - wipe);
			swing = -0.85 * take + 0.5 * wipe;
			wrist = 0.9;
			twist = -0.2 * take;
			nod = -0.2 + 0.1 * wipe;
		} else if (pose > 135.5) {
			// a new coat: holds it up, one arm in, the other one, closes the belt, turns around
			float t = pose - 136.0;
			float a = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.2, 0.28, t));
			float r = smoothstep(0.22, 0.32, t) * (1.0 - smoothstep(0.42, 0.5, t));
			float l = smoothstep(0.38, 0.48, t) * (1.0 - smoothstep(0.56, 0.62, t));
			float b = smoothstep(0.58, 0.66, t) * (1.0 - smoothstep(0.76, 0.82, t));
			float w = smoothstep(0.78, 0.98, t);
			float o = smoothstep(0.78, 0.84, t) * (1.0 - smoothstep(0.96, 1.0, t));
			arm = vec2(-1.2 * a - 0.35 * b, -1.2 * a - 0.35 * b);
			elbow = vec2(-0.15 - 0.4 * a - 1.35 * b);
			grip = 0.6 * b;
			spread = vec2(0.06 + 1.2 * l + 0.7 * o, 0.06 + 1.2 * r + 0.7 * o);
			twist = 0.3 * (l - r);
			nod = 0.25 * b;
			whirl = w * TAU;
			jump = 0.05 * abs(sin(w * 12.6)) * o;
		} else if (pose > 127.5) {
			// it is cold. e: into the gesture and out of it again
			float t = fract(pose);
			float e = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.86, 1.0, t));
			if (pose < 129.5) {
				float s = sin(t * 60.0);
				arm = vec2(-1.02 * e) + vec2(0.05, -0.05) * s * e;
				elbow = vec2(-0.15 - 1.85 * e);
				grip = 0.68 * e;
				bend = 0.16 * e;
				nod = (0.12 + 0.12 * sin(t * 18.0)) * e;
				hip = vec2(-0.14, -0.08) * e;
				knee = vec2(0.28, 0.18) * e;
			} else if (pose < 131.5) {
				// hugs the shoulders
				arm = vec2(-0.95 * e);
				elbow = vec2(-0.15 - 1.35 * e);
				grip = 1.05 * e;
				lean = 0.035 * sin(t * 170.0) * e;
				bend = 0.14 * e;
				nod = 0.12 * e;
				knee = vec2(0.22) * e;
				hip = vec2(-0.12) * e;
			} else if (pose < 133.5) {
				// stamps with both feet by turns
				float s = sin(t * 38.0);
				hip = vec2(max(s, 0.0), max(-s, 0.0)) * -0.85 * e;
				knee = -1.35 * hip;
				arm = vec2(-0.35 * e) + vec2(-0.3, 0.3) * s * e;
				elbow = vec2(-0.15 - 1.35 * e);
				spread = vec2(0.06 + 0.2 * e);
				lean = 0.04 * s * e;
			} else {
				// both palms to the fire, now and then rubbed
				float s = sin(TIME * 1.1 + seed * 40.0);
				float rub = smoothstep(0.3, 0.7, s);
				arm = vec2(-0.95) + vec2(0.1, -0.1) * sin(TIME * 9.0) * rub;
				elbow = vec2(-0.45 - 0.5 * rub);
				grip = 0.12 + 0.5 * rub;
				bend = 0.16;
				nod = 0.06;
				hip = vec2(-0.12, 0.04);
				knee = vec2(0.2, 0.08);
			}
		} else if (pose > 125.5) {
			// cuts along the hide, then moves it on
			float t = pose - 126.0;
			float go = smoothstep(0.0, 0.7, t) * (1.0 - smoothstep(0.78, 1.0, t));
			arm = vec2(-0.95, -0.55 - 0.45 * go);
			elbow = vec2(-0.35, -0.85 + 0.5 * go);
			swing = 0.25;
			wrist = 1.05;
			roll = 0.35 * sin(t * 44.0) * step(t, 0.72);
			bend = 0.3 + 0.08 * go;
			nod = 0.1;
			hip = vec2(-0.2, 0.15);
			knee = vec2(0.25, 0.05);
		} else if (pose > 119.5) {
			// on the table; the angles of the arms are also in PersonPose
			feet_down = false;
			hip = vec2(-1.42);
			knee = vec2(2.78);
			splay = 0.85;
			if (pose < 121.5) {
				float t = pose - 120.0;
				float u = smoothstep(0.3, 0.62, t) * (1.0 - smoothstep(0.78, 1.0, t));
				arm = vec2(-0.62, -0.68 - 1.3 * u);
				elbow = vec2(-1.15, -1.2 + 0.55 * u);
				spread = vec2(0.06, 0.06 + 0.4 * u);
				grip = 0.4 * (1.0 - u);
				bend = 0.2 - 0.12 * u;
				nod = 0.24 - 0.2 * u;
			} else if (pose < 123.5) {
				float t = pose - 122.0;
				arm = vec2(-1.0);
				elbow = vec2(-1.95);
				grip = 0.62;
				bend = 0.14;
				nod = 0.2 - 0.3 * smoothstep(0.5, 0.56, t) * (1.0 - smoothstep(0.7, 0.9, t));
				turned = 0.3 * smoothstep(0.5, 0.56, t) * (1.0 - smoothstep(0.7, 0.9, t));
			} else {
				float t = pose - 124.0;
				float s = sin(t * 40.0) * (1.0 - smoothstep(0.38, 0.45, t));
				arm = vec2(-1.2 + 0.24 * s);
				elbow = vec2(-0.55 - 0.2 * s);
				spread = vec2(0.02);
				nod = -0.05 + 0.08 * sin(t * 14.0) * step(0.45, t);
				lean = 0.0;
			}
		} else if (pose > 115.5) {
			// new shoes: looks at the one, at the other, stamps, and a hop for joy
			float t = pose - 116.0;
			float a = smoothstep(0.02, 0.12, t) * (1.0 - smoothstep(0.26, 0.34, t));
			float b = smoothstep(0.36, 0.46, t) * (1.0 - smoothstep(0.58, 0.66, t));
			float h = abs(sin((t - 0.68) * 19.6)) * step(0.68, t) * step(t, 0.999);
			hip = vec2(-0.75 * a, -0.75 * b) - 0.3 * h;
			knee = vec2(0.45 * a, 0.45 * b) + 0.5 * h;
			nod = 0.4 * max(a, b) - 0.1 * h;
			bend = 0.16 * max(a, b);
			turned = 0.25 * (b - a);
			arm = vec2(-0.2 - 1.5 * h);
			elbow = vec2(-0.3);
			spread = vec2(0.12 + 0.45 * max(a, b));
			jump = 0.16 * h;
		} else if (pose > 109.5) {
			// the shoemaker on the stool: the angles of the arms in 112 and 114 are also in PersonPose
			feet_down = false;
			hip = vec2(-1.47);
			knee = vec2(1.3, 1.45);
			if (pose < 111.5) {
				float t = pose - 110.0;
				float lift = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(0.66, 0.78, t));
				arm = vec2(-0.6, -0.5 - 0.85 * lift);
				elbow = vec2(-1.15, -1.15 - 0.75 * lift);
				grip = 0.35;
				swing = 0.25;
				wrist = 1.9 - 0.9 * lift;
				bend = 0.14 - 0.06 * lift;
				nod = 0.24;
			} else if (pose < 113.5) {
				float w = 0.5 - 0.5 * cos((pose - 112.0) * TAU);
				arm = vec2(-0.6 - 0.35 * w);
				elbow = vec2(-1.25 + 0.45 * w);
				grip = 0.6 * (1.0 - w);
				spread = vec2(0.06 + 0.75 * w);
				bend = 0.12 - 0.08 * w;
				nod = 0.24 - 0.1 * w;
			} else {
				float t = pose - 114.0;
				float e = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.85, 1.0, t));
				arm = vec2(-0.5, -0.6 - 1.15 * e);
				elbow = vec2(-1.0, -1.1 + 0.35 * e);
				swing = 0.35;
				nod = 0.2 - 0.42 * e;
				lean = 0.07 * sin(t * TAU) * e;
				turned = 0.0;
			}
		} else if (pose > 107.5) {
			// scrapes a hide on the beam: leans on the knife, pushes it down, draws it back
			float t = pose - 108.0;
			float push = smoothstep(0.08, 0.5, t) * (1.0 - smoothstep(0.62, 0.96, t));
			arm = vec2(-0.7 - 0.35 * push);
			elbow = vec2(-0.7 + 0.45 * push);
			spread = vec2(0.0);
			bend = 0.3 + 0.38 * push;
			nod = -0.12 - 0.1 * push;
			hip = vec2(-0.55, 0.32);
			knee = vec2(0.6, 0.12);
		} else if (pose > 79.5) {
			// what people do while they stand about (Idling): each gesture begins and ends in the plain standing pose
			int kind = int(floor(pose * 0.5)) * 2;
			float t = pose - float(kind);
			float e = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.84, 1.0, t));
			float w = TIME * 0.9 + seed * 40.0;
			bend = 0.015 * sin(w * 1.3);
			lean = 0.018 * sin(w * 0.37);
			if (kind == 80) {
				// a good stretch
				arm = vec2(-2.75) * e;
				elbow = vec2(-0.15 - 0.5 * (1.0 - e) * e * 4.0);
				spread = vec2(0.06 - 0.45 * e);
				bend -= 0.2 * e;
				nod = -0.3 * e;
				lean += 0.12 * sin((t - 0.2) * 10.0) * e;
			} else if (kind == 82) {
				// scratches the head
				arm.y = -2.6 * e;
				elbow.y = -0.15 - 1.75 * e + 0.16 * sin(t * 45.0) * e;
				swing = 0.35 * e;
				nod = 0.16 * e;
				lean += 0.05 * e;
				turned = 0.25 * e;
			} else if (kind == 84) {
				// hands on the hips, looks to one side and to the other
				arm = vec2(0.42 * e);
				elbow = vec2(-0.15 - 1.35 * e);
				grip = 0.75 * e;
				spread = vec2(0.06 + 1.9 * e);
				turned = 0.75 * sin((t - 0.12) * TAU) * e;
				hip = vec2(0.1, -0.1) * e;
				lean += 0.05 * e;
			} else if (kind == 86) {
				// wipes the forehead
				arm.y = -2.15 * e;
				elbow.y = -0.15 - 1.5 * e;
				swing = (0.35 + 0.35 * sin(t * 13.0)) * e;
				bend += 0.1 * e;
				nod = -0.05 * e;
			} else if (kind == 88) {
				// a hand over the eyes: what is that over there?
				arm.y = -2.15 * e;
				elbow.y = -0.15 - 1.5 * e;
				swing = 0.45 * e;
				bend += 0.12 * e;
				nod = -0.12 * e;
				twist = 0.5 * sin((t - 0.15) * 5.2) * e;
				hip = vec2(-0.25, 0.2) * e;
				knee = vec2(0.2, 0.1) * e;
			} else if (kind == 90) {
				// arms crossed, one foot taps
				arm = vec2(-0.42, -0.5) * e;
				elbow = vec2(-0.15) - vec2(1.35, 1.45) * e;
				grip = 1.05 * e;
				hip.x = (-0.16 - 0.09 * max(sin(t * 38.0), 0.0)) * e;
				knee.x = 0.1 * e;
				nod = 0.05 * sin(t * 19.0) * e;
				lean += 0.03 * e;
			} else if (kind == 92) {
				// yawns behind the hand
				arm.x = -1.35 * e;
				elbow.x = -0.15 - 1.85 * e;
				grip = 0.55 * e;
				nod = -0.35 * e;
				bend -= 0.08 * e;
			} else if (kind == 94) {
				// it is cold: rubs the hands and stamps
				float s = sin(t * 40.0);
				arm = vec2(-0.65) * e + vec2(0.12, -0.12) * s * e;
				elbow = vec2(-0.15 - 1.3 * e);
				grip = 0.62 * e;
				bend += 0.1 * e;
				hip = vec2(max(sin(t * 20.0), 0.0), max(-sin(t * 20.0), 0.0)) * -0.35 * e;
				knee = -1.7 * hip;
			} else if (kind == 96) {
				// tells something: the hands help
				float a = t * 15.0 + seed * 20.0;
				arm = -vec2(0.55 + 0.3 * sin(a), 0.65 + 0.35 * sin(a * 0.73 + 1.0)) * e;
				elbow = -0.15 - vec2(0.95 + 0.4 * sin(a * 1.3), 1.0 + 0.4 * sin(a + 2.0)) * e;
				spread = vec2(0.06 + 0.25 * e);
				nod = 0.09 * sin(a * 1.1) * e;
				lean += 0.05 * sin(a * 0.5) * e;
				twist = 0.1 * sin(a * 0.6) * e;
			} else if (kind == 98) {
				// listens, nods, and laughs at the end
				float laugh = smoothstep(0.6, 0.68, t) * (1.0 - smoothstep(0.88, 0.98, t)) * step(0.45, fract(seed * 7.3 + floor(TIME * 0.1) * 0.37));
				arm = vec2(-0.3 * e - 0.25 * laugh);
				elbow = vec2(-0.15 - 1.1 * e);
				grip = 0.8 * e;
				nod = (0.11 * max(sin(t * 24.0), 0.0) * step(t, 0.55) - 0.25 * laugh) * e;
				bend += (0.05 + 0.05 * sin(t * 60.0)) * laugh - 0.1 * laugh;
			} else if (kind == 100) {
				// hops for joy
				float h = abs(sin(t * TAU * 2.0)) * e;
				jump = 0.24 * h;
				knee = vec2(0.5 * h);
				hip = vec2(-0.3 * h);
				arm = vec2(-0.5 - 1.9 * h) * e;
				spread = vec2(0.06 + 0.3 * e * (1.0 - h));
			} else if (kind == 102) {
				// turns round and round with the arms out
				whirl = TAU * 3.0 * smoothstep(0.05, 0.95, t);
				spread = vec2(0.06 + 1.35 * e);
				elbow = vec2(-0.1);
				hip = vec2(0.22, -0.22) * sin(t * TAU * 6.0) * e;
				knee = vec2(0.25) * abs(sin(t * TAU * 6.0)) * e;
				nod = -0.15 * e;
			} else {
				// leans on the stick with both hands
				arm = vec2(-0.55) * e;
				elbow = vec2(-0.15 - 0.45 * e);
				grip = 0.7 * e;
				wrist = 1.0 * e;
				bend += 0.14 * e;
				nod = 0.08 * sin(t * 9.0) * e;
			}
		} else if (pose > 75.5 && pose < 77.5) {
			// sits at a table; from .1 the mug goes up to the mouth and down again
			float t = pose - 76.0;
			float lift = smoothstep(0.1, 0.35, t) * (1.0 - smoothstep(0.6, 0.85, t));
			feet_down = false;
			hip = vec2(-1.47);
			knee = vec2(1.3);
			arm = vec2(-0.7, -0.7 - 0.35 * lift);
			elbow = vec2(-0.8, -0.85 - 1.05 * lift);
			swing = 0.55 * lift;
			wrist = 1.5 + 0.5 * lift;
			grip = 0.3;
			bend = 0.06 + 0.015 * sin(TIME * 0.9 + seed * 40.0);
			nod = 0.07 * sin(TIME * 0.6 + seed * 40.0) - 0.22 * lift;
		} else if (pose > 67.5) {
			float a = (pose - floor(pose * 0.5) * 2.0) * TAU;
			float s = sin(a);
			if (pose < 69.5) {
				// hand in hand with the neighbours, kicking to the left and to the right
				hip = vec2(-max(s, 0.0), -max(-s, 0.0)) * 0.75;
				knee = vec2(max(s, 0.0), max(-s, 0.0)) * 0.55;
				arm = vec2(0.0);
				elbow = vec2(-0.1);
				spread = vec2(1.25 + 0.12 * cos(a));
				lean = 0.07 * s;
				nod = -0.08;
			} else if (pose < 71.5) {
				float open = 0.5 + 0.5 * cos(a * 2.0);
				arm = vec2(-1.0);
				elbow = vec2(-0.75);
				grip = 0.95 - 0.7 * open;
				lean = 0.05 * s;
				bend = 0.03;
				nod = 0.05 * s;
			} else if (pose < 73.5) {
				arm = vec2(-1.5, -1.0);
				elbow = vec2(-0.15, -1.15 + 0.35 * s);
				swing = 0.75 + 0.3 * s;
				wrist = 1.2;
				spread = vec2(0.12, 0.35);
				lean = 0.06 * sin(a * 0.5);
				nod = 0.1;
				hip = vec2(-0.12, 0.12);
			} else if (pose < 75.5) {
				arm = vec2(-0.95) + vec2(0.03, -0.03) * s;
				elbow = vec2(-1.45) + vec2(0.05, -0.05) * s;
				grip = 0.75;
				lean = 0.06 * s;
				bend = 0.04 + 0.03 * cos(a);
			} else {
				// one hand after the other on the drum at the belly
				arm = vec2(-0.45) + vec2(0.18, -0.18) * s;
				elbow = vec2(-1.15) + vec2(0.4, -0.4) * s;
				wrist = 1.1;
				grip = 0.3;
				lean = 0.04 * s;
				nod = 0.1 + 0.05 * cos(a * 2.0);
			}
		} else if (pose > 63.5) {
			// picks from a bush (64) or high up in a tree (66), one hand after the other; the left one brings it to the basket
			bool high = pose > 65.5;
			float s = sin((pose - (high ? 66.0 : 64.0)) * TAU);
			hip = vec2(-0.12, 0.1);
			knee = vec2(0.15, 0.05);
			bend = high ? -0.06 : 0.24 + 0.04 * s;
			arm = high ? vec2(-2.35, -2.35) + vec2(0.35, -0.35) * s : vec2(-1.05) + vec2(0.25, -0.25) * s;
			elbow = high ? vec2(-0.3) + vec2(-0.35, 0.35) * s : vec2(-0.5) + vec2(-0.3, 0.3) * s;
			grip = 0.15;
			nod = high ? -0.4 : 0.12;
		}
	}
	if (head >= 128 && !lying) {
		bend += 0.2;
		nod -= 0.16;
	}

	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (lying && bone != 1) {
		// flat under the blanket
		v.z = v.z * 0.3 - 0.06;
	}
	int right = bone & 1;
	float side = right == 1 ? 1.0 : -1.0;
	// how much lower the hips are with bent legs: the lower foot stays on the ground
	vec2 leg = 0.3 * cos(hip) + 0.35 * cos(hip + knee);
	float down = feet_down ? HIP - max(leg.x, leg.y) : 0.0;
	if (bone >= 6 && bone <= 9) {
		float h = right == 1 ? hip.y : hip.x;
		if (bone >= 8) {
			turn_x(v, n, right == 1 ? knee.y : knee.x, KNEE, 0.0);
		}
		turn_x(v, n, h, HIP, 0.0);
		if (splay > 0.0) {
			if (bone >= 8) {
				// the shin turns inwards around the knee
				float far = -0.3 * sin(h);
				v.z -= far;
				turn_y(v, n, side * splay, side * 0.13);
				v.z += far;
			}
			turn_y(v, n, side * splay * 0.75, side * 0.13);
		}
	} else if (bone == 10) {
		// a skirt follows both legs: the front the one ahead, the back the other
		float h = v.z > 0.0 ? min(hip.x, hip.y) : max(hip.x, hip.y);
		float k = max(min(knee.x, knee.y), 0.0);
		float middle = (hip.x + hip.y) * 0.5;
		h = mix(middle, h, 0.8);
		if (v.y < HIP) {
			if (v.y < KNEE) {
				turn_x(v, n, feet_down ? k * 0.5 : k, KNEE, 0.0);
			}
			turn_x(v, n, h, HIP, 0.0);
		}
	} else {
		if (bone == 1) {
			v.y = NECK + (v.y - NECK) * (1.0 + 0.045 * float((head % 128) / 8));
			v.xz *= 1.0 + 0.045 * float((head % 128) / 8);
			turn_x(v, n, nod, NECK, 0.0);
			turn_y(v, n, turned, 0.0);
		} else if (bone == 12) {
			v.z += slide;
		} else if (bone >= 2) {
			bool tool = bone == 11;
			float u = right == 1 ? arm.y : arm.x;
			float e = right == 1 ? elbow.y : elbow.x;
			float x = side * ARM_X;
			if (tool) {
				turn_z(v, n, roll, x, HAND);
				turn_x(v, n, wrist, HAND, 0.0);
			}
			if (bone == 14) {
				v.y += arrow;
			}
			if (bone >= 4) {
				turn_x(v, n, e, ELBOW, 0.0);
			}
			turn_x(v, n, u, SHOULDER, 0.0);
			turn_y(v, n, -side * grip - (right == 1 ? swing : -turned), x);
			if (tool && straight) {
				vec3 hand = vec3(x, HAND, 0.0);
				vec3 none = vec3(0.0);
				turn_x(hand, none, e, ELBOW, 0.0);
				turn_x(hand, none, u, SHOULDER, 0.0);
				turn_y(hand, none, -grip, x);
				v.z -= hand.z;
				turn_y(v, n, grip, hand.x);
				v.z += hand.z;
			}
			turn_z(v, n, side * (right == 1 ? spread.y : spread.x) * (1.0 - grip), x, SHOULDER);
		}
		if (bone != 12) {
			turn_x(v, n, bend, HIP, 0.0);
			turn_y(v, n, twist, 0.0);
			turn_z(v, n, lean, 0.0, HIP);
		}
	}
	if (bone != 12) {
		v.y += jump - down;
		turn_y(v, n, whirl, 0.0);
	}
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	float h = hash(floor(local_pos * 20.0 + 0.01));
	vec3 c = tint;
	if (smeared > 0.5 && local_pos.x > 0.0) {
		// a palm and three fingers, in little voxels (x from the middle of the face to the ear, y up)
		vec2 q = floor(vec2(local_pos.x - 0.1, local_pos.y - 1.315) / 0.017);
		bool palm = q.x >= 0.0 && q.x <= 4.0 && q.y >= 0.0 && q.y <= 2.0;
		bool finger = q.y > 2.0 && q.y <= 5.0 && mod(q.x, 2.0) < 0.5 && q.x >= 0.0 && q.x <= 4.0;
		c = palm || finger ? vec3(0.17, 0.30, 0.62) : c;
	}
	if (soot > 0.5) {
		// smudges in little voxels: here thick, there one still sees who it is
		vec3 q = floor(local_pos * 26.0 + 0.01);
		float thick = 0.62 + 0.38 * hash(q) - 0.4 * step(0.8, hash(floor(local_pos * 11.0 + 0.3) + 7.0));
		c = mix(c, vec3(0.21, 0.20, 0.20) * (0.8 + 0.4 * hash(q + 3.0)), clamp(thick, 0.0, 0.93));
	}
	ALBEDO = to_linear(c * (0.95 + 0.09 * h));
	EMISSION = ALBEDO * glow * 1.4;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}

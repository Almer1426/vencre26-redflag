class_name Ez
## Easing, timing and random helpers ported 1:1 from game.js, so every animation keeps
## the exact curve and timing of the web build.

static var _seeded := false
static var _seed_state := 0


static func seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


static func ease_out(p: float) -> float:
	return 1.0 - pow(1.0 - p, 3.0)


static func ease_in(p: float) -> float:
	return p * p * p


static func ease_in_out(p: float) -> float:
	if p < 0.5:
		return 4.0 * p * p * p
	return 1.0 - pow(-2.0 * p + 2.0, 3.0) / 2.0


## Overshooting ease; `s` controls the overshoot (web `eBack`).
static func ease_back(p: float, s: float = 1.9) -> float:
	if p <= 0.0:
		return 0.0
	if p >= 1.0:
		return 1.0
	var q := p - 1.0
	return 1.0 + (s + 1.0) * q * q * q + s * q * q


static func ease_bounce(p: float) -> float:
	const N := 7.5625
	const D := 2.75
	if p < 1.0 / D:
		return N * p * p
	if p < 2.0 / D:
		p -= 1.5 / D
		return N * p * p + 0.75
	if p < 2.5 / D:
		p -= 2.25 / D
		return N * p * p + 0.9375
	p -= 2.625 / D
	return N * p * p + 0.984375


## Decaying shake offset that starts at `start` and lasts `dur` seconds.
static func shake(t: float, start: float, dur: float, amp: float, freq: float = 38.0) -> Vector2:
	var p := (t - start) / dur
	if p < 0.0 or p > 1.0:
		return Vector2.ZERO
	var k := amp * (1.0 - p)
	return Vector2(k * sin(t * freq * 6.283), k * 0.6 * cos(t * freq * 5.1))


## Uniform random in [0, 1). All gameplay randomness goes through here so debug runs can be
## seeded with the same mulberry32 sequence as an instrumented web build.
static func random() -> float:
	if not _seeded:
		return randf()
	_seed_state = (_seed_state + 0x6D2B79F5) & 0xFFFFFFFF
	var t := _imul(_seed_state ^ (_seed_state >> 15), _seed_state | 1)
	t = ((t + _imul(t ^ (t >> 7), t | 61)) & 0xFFFFFFFF) ^ t
	return float((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0


static func seed_random(seed_value: int) -> void:
	_seeded = true
	_seed_state = seed_value & 0xFFFFFFFF


static func rnd(a: float, b: float) -> float:
	return a + random() * (b - a)


static func pick(items: Array) -> Variant:
	return items[int(floor(random() * items.size()))]


## Fisher-Yates in place, same draw order as the web build.
static func shuffle(items: Array) -> Array:
	for i in range(items.size() - 1, 0, -1):
		var j := int(floor(random() * (i + 1)))
		var held: Variant = items[i]
		items[i] = items[j]
		items[j] = held
	return items


## Math.imul without 64-bit overflow: low 32 bits of a * b for unsigned 32-bit inputs.
static func _imul(a: int, b: int) -> int:
	var a_lo := a & 0xFFFF
	var a_hi := (a >> 16) & 0xFFFF
	var b_lo := b & 0xFFFF
	var b_hi := (b >> 16) & 0xFFFF
	return (a_lo * b_lo + (((a_hi * b_lo + a_lo * b_hi) & 0xFFFF) << 16)) & 0xFFFFFFFF

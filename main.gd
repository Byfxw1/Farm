extends Node2D
# VALLE BRISA - granja pixel art en Godot 4. Todo el arte se genera por codigo.

const MW := 96
const MH := 72
const NAMES := ["Granja", "Prado", "Bosque", "Montaña"]
const COST := [0, 400, 1200, 3000]
# nombre, dias, costo semilla, venta, forma, hoja, fruto, zona, banderas
const CR := [
	["Zanahoria", 2, 10, 22, "root", "#4aa23a", "#f08a24", 0, ""],
	["Rábano", 2, 12, 28, "root", "#5cb04c", "#e2467a", 0, ""],
	["Trigo", 3, 15, 38, "tall", "#8fb04a", "#e8c53a", 0, ""],
	["Col", 3, 20, 52, "head", "#4f9d46", "#8fd36f", 0, ""],
	["Coliflor", 4, 30, 80, "head", "#4f9d46", "#f4f0dc", 0, ""],
	["Tomate", 4, 35, 70, "fruit", "#3f9a3c", "#e0392e", 1, "rg"],
	["Maíz", 5, 45, 110, "tall", "#5fae44", "#f2d34a", 1, "rg corn"],
	["Fresa", 3, 40, 85, "fruit", "#3d9440", "#e8344f", 1, "rg"],
	["Calabaza", 6, 60, 190, "fruit", "#4e9a3c", "#f08c1c", 2, "big"],
	["Girasol", 5, 55, 150, "tall", "#4a9a3a", "#f6d02f", 2, "sun"],
	["Lavanda", 6, 80, 240, "tall", "#6aa05a", "#a77be0", 3, "lav"],
	["Arándano", 7, 100, 320, "fruit", "#35803f", "#4a5fd0", 3, "rg"],
]
const REC := {"hive": {"wood": 12, "stone": 2}, "lamp": {"wood": 4, "stone": 4}, "spr": {"wood": 10, "stone": 8}}
const RN := {"hive": "Colmena (miel)", "lamp": "Farol", "spr": "Aspersor (riega 3x3)"}

var T := 0.0
var rng := RandomNumberGenerator.new()
var coins := 60
var day := 1
var time := 7.0
var inv := {}
var unl := [true, false, false, false]
var tiles := PackedByteArray()
var deco := PackedByteArray()
var objs := {}
var plots := {}
var removed := {}
var rain_day := false
var rs := 6.0
var re := 12.0
var raining := false
var rn := 0.0
var nt := 0.0
var sel := 0
var items := []
var menu_open := false
var tab := 0
var joy_id := -1
var joy_o := Vector2.ZERO
var joy_p := Vector2.ZERO
var pdir := 0
var moving := false
var spos := Vector2(392, 268)
var sv := 0.0

var IM := {}
var GR := []
var TX := {}
var CS := []
var SOIL := []
var PT := []
var CATT := []
var BFT := []
var ICON_T := []
var LT: Texture2D
var mats := []
var water_mat: ShaderMaterial

var world: Node2D
var ys: Node2D
var deco_layer: Node2D
var soil_layer: Node2D
var lock_layer: Node2D
var cursor: Node2D
var player: Sprite2D
var cat: Sprite2D
var cam: Camera2D
var mod: CanvasModulate
var plight: PointLight2D
var fireflies: CPUParticles2D
var lamp_lights := []
var bflies := []
var locks := {}
var snd: AudioStreamPlayer

var ui: CanvasLayer
var hud: Label
var toast: Label
var tw: Tween
var hb: HBoxContainer
var menu_p: PanelContainer
var menu_box: VBoxContainer
var coin_l: Label
var joy_node: Node2D
var rain: CPUParticles2D
var leaves: CPUParticles2D
var sb_n: StyleBoxFlat
var sb_sel: StyleBoxFlat

# ---------------- utilidades de pixel art ----------------
func im(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)

func RS(i: Image, a: Array, c: String) -> void:
	var col := Color(c)
	for k in range(0, a.size(), 4):
		i.fill_rect(Rect2i(a[k], a[k + 1], a[k + 2], a[k + 3]), col)

func tx(i: Image) -> ImageTexture:
	return ImageTexture.create_from_image(i)

func n(k: String) -> int:
	return int(inv.get(k, 0))

func zone(x: int, y: int) -> int:
	return (1 if x >= 48 else 0) + (2 if y >= 36 else 0)

func pine(v: int) -> Image:
	var a := im(24, 32)
	RS(a, [11, 24, 2, 8], "#6b3f22")
	RS(a, [12, 24, 1, 8], "#85502c")
	var gc: Array = ["#2f7a3a", "#3c8f46", "#56a857"] if v == 1 else ["#256b34", "#2f7f3f", "#4a9a50"]
	for L in 4:
		var top: int = L * 6
		for y in 9:
			var w: int = int(round((3 + L * 2) * (y + 1) / 9.0)) + 1
			for x in range(-w, w + 1):
				var col: String = gc[2] if (x + y) % 5 == 0 else (gc[0] if x > w * 0.3 else gc[1])
				RS(a, [12 + x, top + y, 1, 1], col)
	return a

func crop_img(d: Array, s: int) -> Image:
	var a := im(16, 16)
	var l: String = d[5]
	var f: String = d[6]
	var fl: String = d[8]
	var sh: String = d[4]
	if s == 0:
		RS(a, [6, 13, 4, 2], "#5a3b20")
		RS(a, [7, 12, 2, 1], l)
		return a
	var h: int = [0, 4, 8, 12][s]
	if sh == "tall":
		var sun: bool = "sun" in fl
		var corn: bool = "corn" in fl
		var lav: bool = "lav" in fl
		var plain: bool = not sun and not corn and not lav
		var col: String = f if (s == 3 and plain) else l
		var xs: Array = [7] if sun else [3, 6, 9, 12]
		for i in xs.size():
			var x: int = xs[i]
			var hh: int = h - (i % 2) * 2
			RS(a, [x, 15 - hh, 1, hh], col)
			RS(a, [x - 1, 15 - hh + 3, 1, 1, x + 1, 15 - hh + 5, 1, 1], l)
			if s == 3:
				if sun:
					RS(a, [x - 2, 15 - hh - 2, 5, 5], f)
					RS(a, [x - 1, 15 - hh - 1, 3, 3], "#6b4420")
				elif corn:
					RS(a, [x + 1, 15 - hh + 4, 2, 3], f)
				elif lav:
					RS(a, [x, 15 - hh - 2, 1, 4, x - 1, 15 - hh - 1, 1, 2], f)
				else:
					RS(a, [x, 15 - hh - 1, 1, 3], "#c99a1e")
	elif sh == "head":
		if s == 1:
			RS(a, [5, 12, 6, 3], l)
		if s == 2:
			RS(a, [3, 9, 10, 6], l)
			RS(a, [4, 12, 8, 1], "#3a8a38")
		if s == 3:
			RS(a, [2, 8, 12, 7], l)
			RS(a, [4, 4, 8, 8], f)
			RS(a, [5, 5, 2, 2], "#ffffff")
			RS(a, [4, 12, 8, 1], "#3a8a38")
	elif sh == "root":
		var xs2: Array = [5, 8, 11]
		for i in 3:
			var hh2: int = [0, 3, 6, 8][s] - (i % 2)
			RS(a, [xs2[i], 15 - hh2, 2, hh2], l)
		if s == 3:
			RS(a, [6, 13, 4, 2], f)
	else:
		if s == 1:
			RS(a, [6, 11, 4, 4], l)
		if s >= 2:
			RS(a, [3, 8, 10, 7], l)
			RS(a, [3, 13, 10, 2], "#2e7a2e")
		if s == 3:
			if "big" in fl:
				RS(a, [4, 8, 8, 7], f)
				RS(a, [7, 6, 2, 2], "#4e7a2c")
				RS(a, [6, 9, 1, 5, 9, 9, 1, 5], "#d37a14")
			else:
				RS(a, [4, 9, 2, 2, 10, 8, 2, 2, 7, 12, 2, 2, 11, 12, 2, 2, 5, 13, 2, 2], f)
	return a

func player_img(d: int, fr: int) -> Image:
	var a := im(16, 16)
	var sk := "#f0c090"
	RS(a, [5, 0, 6, 2], "#e6c15a")
	RS(a, [3, 2, 10, 1], "#d9ab46")
	if d == 1:
		RS(a, [5, 3, 6, 4], "#6b4a2a")
	else:
		RS(a, [5, 3, 6, 4], sk)
		if d == 0:
			RS(a, [6, 4, 1, 1, 9, 4, 1, 1], "#222222")
		elif d == 2:
			RS(a, [5, 4, 1, 1], "#222222")
		else:
			RS(a, [10, 4, 1, 1], "#222222")
	RS(a, [4, 7, 8, 3], "#d9524a")
	RS(a, [5, 9, 6, 3], "#3f6fb5")
	RS(a, [3, 7, 1, 3, 12, 7, 1, 3], sk)
	var lo: int = 1 if fr == 1 else 0
	var ro: int = 1 if fr == 2 else 0
	RS(a, [5, 12, 2, 4 - lo, 9, 12, 2, 4 - ro], "#33406e")
	RS(a, [5, 15 - lo, 2, 1, 9, 15 - ro, 2, 1], "#4a3020")
	return a

func cat_img(sit: bool) -> Image:
	var a := im(14, 10)
	var c := "#e0b878"
	if sit:
		RS(a, [3, 3, 5, 6, 6, 1, 4, 3, 6, 0, 1, 1, 9, 0, 1, 1, 2, 7, 1, 3], c)
		RS(a, [7, 2, 1, 1], "#222222")
	else:
		RS(a, [2, 4, 8, 4, 9, 2, 4, 3, 9, 1, 1, 1, 12, 1, 1, 1, 0, 3, 2, 1, 3, 8, 1, 2, 8, 8, 1, 2], c)
		RS(a, [11, 3, 1, 1], "#222222")
	return a

func tool_img(k: int) -> Image:
	var a := im(16, 16)
	for i in 11:
		if k != 1:
			RS(a, [2 + i, 13 - i, 2, 2], "#8b5a2b")
	if k == 0:
		RS(a, [10, 1, 5, 3, 13, 4, 2, 3], "#aab4be")
	elif k == 1:
		RS(a, [3, 6, 9, 7, 11, 5, 4, 2, 2, 7, 1, 4], "#6b9ad0")
		RS(a, [4, 7, 7, 1], "#9bc0ea")
	elif k == 2:
		RS(a, [9, 1, 6, 6], "#aab4be")
		RS(a, [9, 1, 2, 6], "#d0d8e0")
	else:
		RS(a, [3, 1, 12, 2, 3, 1, 2, 5, 13, 1, 2, 5], "#aab4be")
	return a

func make_tex() -> void:
	for v in 3:
		var a := im(16, 16)
		RS(a, [0, 0, 16, 16], "#5fae4e")
		for k in 14:
			RS(a, [rng.randi() % 16, rng.randi() % 16, 1, 1], "#559f46" if rng.randf() < .5 else "#6dbb58")
		if v == 1:
			RS(a, [4, 9, 1, 2, 5, 8, 1, 2], "#7ccb62")
		if v == 2:
			RS(a, [10, 4, 1, 2], "#7ccb62")
		GR.append(a)
	var s := im(16, 16)
	RS(s, [0, 0, 16, 16], "#e3d08f")
	for k in 10:
		RS(s, [rng.randi() % 16, rng.randi() % 16, 1, 1], "#d1bd7c")
	IM["sand"] = s
	var r := im(16, 16)
	RS(r, [0, 0, 16, 16], "#8d8a80")
	for k in 14:
		RS(r, [rng.randi() % 16, rng.randi() % 16, 1, 1], "#7b786f" if rng.randf() < .5 else "#9d9a90")
	IM["rockg"] = r
	var p := im(16, 16)
	RS(p, [0, 0, 16, 16], "#bdbab0")
	RS(p, [0, 0, 16, 1, 0, 8, 16, 1, 0, 0, 1, 8, 8, 8, 1, 8], "#a19e94")
	for k in 6:
		RS(p, [rng.randi() % 16, rng.randi() % 16, 1, 1], "#cfccc2")
	IM["path"] = p
	var w := im(16, 16)
	RS(w, [0, 0, 16, 16], "#3a7fc6")
	IM["water"] = w
	for wet in 2:
		var so := im(16, 16)
		RS(so, [0, 0, 16, 16], "#4d321f" if wet == 1 else "#7b5232")
		for y in range(2, 16, 4):
			RS(so, [0, y, 16, 1], "#3e2819" if wet == 1 else "#6a4428")
		for k in 8:
			RS(so, [rng.randi() % 16, rng.randi() % 16, 1, 1], "#5b3d27" if wet == 1 else "#8c6039")
		RS(so, [0, 0, 16, 1], "#38241a" if wet == 1 else "#5a3a22")
		SOIL.append(tx(so))
	var tu := im(16, 16)
	RS(tu, [5, 10, 1, 4, 9, 10, 1, 4], "#4b9a3e")
	RS(tu, [7, 8, 1, 6, 8, 9, 1, 2], "#6bbb55")
	TX["tuft"] = tx(tu)
	var fc := ["#e5484d", "#f6d02f", "#f4f0e6", "#e879c0"]
	for i in 4:
		var f := im(16, 16)
		RS(f, [8, 9, 1, 5], "#3f8a3a")
		RS(f, [6, 11, 2, 1], "#4b9a3e")
		RS(f, [7, 7, 3, 3], fc[i])
		RS(f, [8, 8, 1, 1], "#f6d02f")
		TX["flw%d" % i] = tx(f)
	TX["pine0"] = tx(pine(0))
	TX["pine1"] = tx(pine(1))
	var b := im(16, 32)
	RS(b, [7, 14, 2, 18], "#ece9df")
	RS(b, [7, 18, 1, 1, 8, 23, 1, 1, 7, 27, 1, 1], "#333333")
	for k in 70:
		var an := rng.randf() * 6.28
		var dd := rng.randf() * 7.0
		RS(b, [int(8 + cos(an) * dd), int(8 + sin(an) * dd * 1.3), 2, 2], "#7fcb5e" if rng.randf() < .5 else "#a2dc7a")
	TX["birch"] = tx(b)
	var ro := im(16, 16)
	RS(ro, [3, 6, 10, 7], "#8a8d92")
	RS(ro, [5, 4, 6, 3], "#9ca0a6")
	RS(ro, [4, 11, 9, 2], "#6e7176")
	RS(ro, [6, 5, 3, 1], "#c0c4c9")
	TX["rock"] = tx(ro)
	var hv := im(16, 16)
	RS(hv, [3, 6, 10, 3], "#e8b830")
	RS(hv, [4, 3, 8, 3], "#f3cc48")
	RS(hv, [5, 1, 6, 2], "#f8dc6a")
	RS(hv, [3, 9, 10, 3], "#e0a828")
	RS(hv, [7, 10, 2, 2], "#4a2c10")
	RS(hv, [3, 12, 10, 3], "#8a5a2a")
	TX["hive"] = tx(hv)
	var lp := im(16, 16)
	RS(lp, [7, 6, 2, 9, 5, 14, 6, 2], "#2b2b33")
	RS(lp, [5, 2, 6, 5], "#33333b")
	RS(lp, [6, 3, 4, 3], "#ffb347")
	RS(lp, [6, 3, 2, 1], "#fff0b0")
	TX["lamp"] = tx(lp)
	var sp := im(16, 16)
	RS(sp, [7, 8, 2, 6], "#7d8793")
	RS(sp, [5, 7, 6, 2], "#9aa5b1")
	RS(sp, [7, 6, 2, 1], "#6bb8f0")
	RS(sp, [5, 14, 6, 1], "#5c6670")
	TX["spr"] = tx(sp)
	var sh := im(14, 5)
	RS(sh, [2, 0, 10, 5, 0, 1, 14, 3], "#000000")
	var shc := Color(0, 0, 0, 0.25)
	for y in 5:
		for x in 14:
			if sh.get_pixel(x, y).a > 0:
				sh.set_pixel(x, y, shc)
	TX["shadow"] = tx(sh)
	var ln := im(1, 8)
	RS(ln, [0, 0, 1, 8], "#cfe4ff")
	TX["line"] = tx(ln)
	for i in CR.size():
		var arr := []
		for st in 4:
			arr.append(tx(crop_img(CR[i], st)))
		CS.append(arr)
	for d in 4:
		var arr2 := []
		for fr in 3:
			arr2.append(tx(player_img(d, fr)))
		PT.append(arr2)
	CATT = [tx(cat_img(false)), tx(cat_img(true))]
	for c in ["#ff4fa0", "#4fe07a", "#4fa8ff", "#ffd24f"]:
		var o1 := im(7, 4)
		RS(o1, [0, 0, 3, 3, 4, 0, 3, 3], c)
		RS(o1, [3, 0, 1, 4], "#222222")
		var o2 := im(7, 4)
		RS(o2, [1, 1, 2, 2, 4, 1, 2, 2], c)
		RS(o2, [3, 1, 1, 3], "#222222")
		BFT.append([tx(o1), tx(o2)])
	for k in 4:
		ICON_T.append(tx(tool_img(k)))
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 256
	LT = gt

func make_mats() -> void:
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform float amp = 1.5;\nuniform float wind = 1.0;\nvoid vertex() {\n\tfloat ph = MODEL_MATRIX[3].x * 0.07 + MODEL_MATRIX[3].y * 0.05;\n\tVERTEX.x += sin(TIME * 1.8 + ph) * amp * wind * (1.0 - UV.y);\n}\n"
	for a in [2.2, 1.4, 0.9]:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("amp", a)
		mats.append(m)
	var ws := Shader.new()
	ws.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec2 p = floor(UV * vec2(1536.0, 1152.0));\n\tfloat w = sin(p.x * 0.5 + TIME * 1.5 + sin(p.y * 0.35 + TIME) * 2.0) + sin(p.y * 0.9 - TIME * 1.2 + p.x * 0.2);\n\tvec4 c = texture(TEXTURE, UV);\n\tif (c.a > 0.0) {\n\t\tif (w > 1.55) { c.rgb = mix(c.rgb, vec3(0.75, 0.9, 1.0), 0.55); }\n\t\telse if (w < -1.6) { c.rgb *= 0.85; }\n\t}\n\tCOLOR = c;\n}\n"
	water_mat = ShaderMaterial.new()
	water_mat.shader = ws

func spr(par: Node, t: Texture2D, p: Vector2, mat: Material = null) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = t
	s.centered = false
	s.offset = Vector2(-t.get_width() / 2.0, -t.get_height())
	s.position = p
	s.material = mat
	par.add_child(s)
	return s

func add_shadow(s: Sprite2D, w: float = 1.0) -> void:
	var sh := Sprite2D.new()
	sh.texture = TX["shadow"]
	sh.show_behind_parent = true
	sh.position = Vector2(0, -1)
	sh.scale = Vector2(w, 1)
	s.add_child(sh)

# ---------------- mundo ----------------
func gen() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	tiles.resize(MW * MH)
	deco.resize(MW * MH)
	objs.clear()
	var lk := [[40.0, 26.0, 5.0, 3.5], [78.0, 10.0, 8.0, 5.0], [12.0, 54.0, 4.5, 3.0], [72.0, 56.0, 10.0, 7.0], [28.0, 6.0, 3.0, 2.0]]
	for y in MH:
		for x in MW:
			var i: int = y * MW + x
			var z: int = zone(x, y)
			var t := 0
			for a in lk:
				var d: float = pow((x - a[0]) / a[2], 2) + pow((y - a[1]) / a[3], 2)
				if d < 1.0:
					t = 1
				elif d < 1.7 and t == 0:
					t = 3
			if t == 0 and z == 3 and sin(x * 0.4) + cos(y * 0.35) > 0.3:
				t = 4
			if (x >= 20 and x <= 28 and y >= 10 and y <= 13) or (x == 24 and y >= 14 and y <= 22) or (y == 22 and x >= 24 and x <= 40 and t == 0):
				t = 2
			tiles[i] = t
			var q := r.randf()
			deco[i] = 0
			if t == 0:
				if q < 0.1:
					deco[i] = 1
				elif q < (0.2 if z == 1 else 0.13):
					deco[i] = 2 + r.randi() % 4
			var near: bool = Vector2(x - 24, y - 16).length() < 7.0
			var edge: bool = x < 2 or y < 2 or x >= MW - 2 or y >= MH - 2
			var u := r.randf()
			var vv := r.randf()
			var tp := 0.05
			var rk := 0.025
			if z == 1:
				tp = 0.16
			elif z == 2:
				tp = 0.03 if sin(x * 0.35) * cos(y * 0.3) > 0.6 else 0.48
			elif z == 3:
				tp = 0.07
				rk = 0.16
			if t == 4:
				rk = 0.3
			if edge:
				tp = 0.6
			if not near and t != 1 and t != 2 and t != 3 and not removed.has(i):
				if u < tp:
					var tv := 0
					if z == 1 and vv < 0.4:
						tv = 2
					elif vv < 0.5:
						tv = 1
					objs[i] = {"t": "tree", "v": tv, "hp": 4}
				elif u > 1.0 - rk:
					objs[i] = {"t": "rock", "hp": 3}

func build_ground() -> void:
	var g := im(MW * 16, MH * 16)
	var wm := im(MW * 16, MH * 16)
	var full := Rect2i(0, 0, 16, 16)
	for y in MH:
		for x in MW:
			var t: int = tiles[y * MW + x]
			var src: Image = GR[(x * 7 + y * 13) % 3]
			if t == 2:
				src = IM["path"]
			elif t == 3:
				src = IM["sand"]
			elif t == 4:
				src = IM["rockg"]
			g.blit_rect(src, full, Vector2i(x * 16, y * 16))
			if t == 1:
				wm.blit_rect(IM["water"], full, Vector2i(x * 16, y * 16))
	var gs := Sprite2D.new()
	gs.texture = tx(g)
	gs.centered = false
	gs.z_index = -20
	world.add_child(gs)
	var ws := Sprite2D.new()
	ws.texture = tx(wm)
	ws.centered = false
	ws.z_index = -19
	ws.material = water_mat
	world.add_child(ws)

func spawn_obj(i: int) -> void:
	var o: Dictionary = objs[i]
	var x: int = i % MW
	var y: int = i / MW
	var p := Vector2(x * 16 + 8, y * 16 + 16)
	var s: Sprite2D
	match o["t"]:
		"tree":
			var key: String = "birch" if o["v"] == 2 else "pine%d" % o["v"]
			s = spr(ys, TX[key], p, mats[0])
			add_shadow(s, 1.3)
		"rock":
			s = spr(ys, TX["rock"], p)
		"hive":
			s = spr(ys, TX["hive"], p)
		"spr":
			s = spr(ys, TX["spr"], p)
		"lamp":
			s = spr(ys, TX["lamp"], p)
			var L := PointLight2D.new()
			L.texture = LT
			L.color = Color("#ffb764")
			L.texture_scale = 0.7
			L.energy = 0.0
			L.position = Vector2(0, -8)
			s.add_child(L)
			lamp_lights.append(L)
	o["node"] = s

func build_nodes() -> void:
	for i in MW * MH:
		var d: int = deco[i]
		if d > 0 and not objs.has(i):
			var x: int = i % MW
			var y: int = i / MW
			var k: String = "tuft" if d == 1 else "flw%d" % (d - 2)
			spr(deco_layer, TX[k], Vector2(x * 16 + 8, y * 16 + 16), mats[1])
	for i in objs.keys():
		spawn_obj(i)
	for i in plots.keys():
		refresh_plot(i)
	soil_layer.queue_redraw()

func stage(p: Dictionary) -> int:
	var g: int = CR[p["c"] - 1][1]
	if p["d"] >= g:
		return 3
	return int(floor(float(p["d"]) / g * 3.0))

func refresh_plot(i: int) -> void:
	var p: Dictionary = plots[i]
	if p["c"] > 0:
		var t: Texture2D = CS[p["c"] - 1][stage(p)]
		if p["node"] == null:
			var x: int = i % MW
			var y: int = i / MW
			p["node"] = spr(ys, t, Vector2(x * 16 + 8, y * 16 + 16), mats[2])
		else:
			p["node"].texture = t
			p["node"].offset = Vector2(-t.get_width() / 2.0, -t.get_height())
	elif p["node"] != null:
		p["node"].queue_free()
		p["node"] = null

func draw_soil() -> void:
	for i in plots.keys():
		var p: Dictionary = plots[i]
		soil_layer.draw_texture(SOIL[p["w"]], Vector2((i % MW) * 16, (i / MW) * 16))

# ---------------- datos / guardado ----------------
func new_data() -> void:
	coins = 60
	day = 1
	time = 7.0
	inv = {"s0": 5, "s1": 3}
	unl = [true, false, false, false]
	removed.clear()
	plots.clear()
	for y in range(17, 20):
		for x in range(21, 24):
			plots[y * MW + x] = {"w": 0, "c": 0, "d": 0, "node": null}
	spos = Vector2(24 * 16 + 8, 16 * 16 + 12)

func save_game() -> void:
	var pl := []
	for i in plots.keys():
		var p: Dictionary = plots[i]
		pl.append([i, p["w"], p["c"], p["d"]])
	var pd := []
	for i in objs.keys():
		var o: Dictionary = objs[i]
		if o.has("p"):
			pd.append([i, o["t"], o.get("h", 0)])
	var data := {"coins": coins, "day": day, "time": time, "inv": inv, "unl": unl, "plots": pl, "removed": removed.keys(), "placed": pd, "x": player.position.x, "y": player.position.y}
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func load_data() -> bool:
	if not FileAccess.file_exists("user://save.json"):
		return false
	var f := FileAccess.open("user://save.json", FileAccess.READ)
	if f == null:
		return false
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return false
	coins = int(d["coins"])
	day = int(d["day"])
	time = float(d["time"])
	inv = d["inv"]
	unl = d["unl"]
	plots.clear()
	for e in d["plots"]:
		plots[int(e[0])] = {"w": int(e[1]), "c": int(e[2]), "d": int(e[3]), "node": null}
	removed.clear()
	for k in d["removed"]:
		removed[int(k)] = true
	spos = Vector2(float(d["x"]), float(d["y"]))
	gen()
	for e in d["placed"]:
		objs[int(e[0])] = {"t": e[1], "h": int(e[2]), "p": true}
	return true

# ---------------- inicio ----------------
func _ready() -> void:
	rng.seed = 77
	snd = AudioStreamPlayer.new()
	add_child(snd)
	make_tex()
	make_mats()
	world = Node2D.new()
	add_child(world)
	deco_layer = Node2D.new()
	deco_layer.z_index = -18
	world.add_child(deco_layer)
	soil_layer = Node2D.new()
	soil_layer.z_index = -17
	world.add_child(soil_layer)
	soil_layer.draw.connect(draw_soil)
	ys = Node2D.new()
	ys.y_sort_enabled = true
	world.add_child(ys)
	lock_layer = Node2D.new()
	lock_layer.z_index = 40
	world.add_child(lock_layer)
	mod = CanvasModulate.new()
	add_child(mod)
	if not load_data():
		new_data()
		gen()
	build_ground()
	player = spr(ys, PT[0][0], spos)
	add_shadow(player)
	plight = PointLight2D.new()
	plight.texture = LT
	plight.color = Color("#ffd9a0")
	plight.texture_scale = 0.6
	plight.energy = 0.0
	plight.position = Vector2(0, -8)
	player.add_child(plight)
	cat = spr(ys, CATT[1], spos + Vector2(-14, 4))
	add_shadow(cat, 0.8)
	cam = Camera2D.new()
	cam.zoom = Vector2(3, 3)
	cam.offset = Vector2(0, -34)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = MW * 16
	cam.limit_bottom = MH * 16
	player.add_child(cam)
	cursor = Node2D.new()
	cursor.z_index = 30
	world.add_child(cursor)
	cursor.draw.connect(func(): cursor.draw_rect(Rect2(0.5, 0.5, 15, 15), Color(1, 1, 1, 0.85), false, 1.0))
	fireflies = CPUParticles2D.new()
	fireflies.amount = 36
	fireflies.lifetime = 5.0
	fireflies.preprocess = 3.0
	fireflies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fireflies.emission_rect_extents = Vector2(170, 140)
	fireflies.spread = 180.0
	fireflies.gravity = Vector2.ZERO
	fireflies.initial_velocity_min = 2.0
	fireflies.initial_velocity_max = 9.0
	fireflies.scale_amount_min = 1.2
	fireflies.scale_amount_max = 2.2
	fireflies.color = Color(1, 0.95, 0.5)
	var am := CanvasItemMaterial.new()
	am.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fireflies.material = am
	fireflies.position = Vector2(0, -20)
	fireflies.emitting = false
	player.add_child(fireflies)
	for i in 10:
		var bt: Array = BFT[i % 4]
		var b := Sprite2D.new()
		b.texture = bt[0]
		b.z_index = 20
		b.position = spos + Vector2(rng.randf_range(-90, 90), rng.randf_range(-130, 130))
		world.add_child(b)
		bflies.append({"n": b, "a": rng.randf() * 6.0, "s": i, "t": bt})
	var zc := [Vector2(72, 18), Vector2(24, 54), Vector2(72, 54)]
	for z in range(1, 4):
		if not unl[z]:
			add_lock(z, zc[z - 1])
	build_nodes()
	build_ui()
	mk_items()
	new_weather()
	toast_msg("Bienvenido a Valle Brisa")

func add_lock(z: int, c: Vector2) -> void:
	var r := ColorRect.new()
	r.color = Color(0.05, 0.09, 0.16, 0.6)
	r.position = Vector2((z % 2) * 48 * 16, (z / 2) * 36 * 16)
	r.size = Vector2(48 * 16, 36 * 16)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_layer.add_child(r)
	var l := Label.new()
	l.text = "%s\n%d monedas" % [NAMES[z], COST[z]]
	l.position = c * 16 - Vector2(60, 12)
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(120, 0)
	lock_layer.add_child(l)
	locks[z] = [r, l]

# ---------------- interfaz ----------------
func mk_sb(c: Color, b: Color, r: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = b
	s.set_border_width_all(3)
	s.set_corner_radius_all(r)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func mk_btn(t: String, pos_anchor: Control.LayoutPreset, off: Vector4, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.set_anchors_preset(pos_anchor)
	b.offset_left = off.x
	b.offset_top = off.y
	b.offset_right = off.z
	b.offset_bottom = off.w
	b.button_down.connect(cb)
	return b

func build_ui() -> void:
	sb_n = mk_sb(Color(0.05, 0.08, 0.06, 0.78), Color(1, 1, 1, 0.45))
	sb_sel = mk_sb(Color(0.25, 0.2, 0.05, 0.9), Color("#ffd54a"))
	var th := Theme.new()
	th.default_font_size = 26
	th.set_stylebox("normal", "Button", sb_n)
	th.set_stylebox("hover", "Button", sb_n)
	th.set_stylebox("pressed", "Button", mk_sb(Color(0.6, 0.38, 0.12, 0.95), Color("#ffd54a")))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_stylebox("panel", "PanelContainer", mk_sb(Color(0.04, 0.08, 0.05, 0.96), Color("#8fd36f"), 8))
	var lay := CanvasLayer.new()
	lay.layer = 5
	add_child(lay)
	leaves = CPUParticles2D.new()
	leaves.amount = 16
	leaves.lifetime = 12.0
	leaves.preprocess = 10.0
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaves.direction = Vector2(1, 0.25)
	leaves.spread = 15.0
	leaves.gravity = Vector2(0, 5)
	leaves.initial_velocity_min = 25.0
	leaves.initial_velocity_max = 50.0
	leaves.scale_amount_min = 2.5
	leaves.scale_amount_max = 3.5
	var gr := Gradient.new()
	gr.set_color(0, Color("#7bbf4a"))
	gr.set_color(1, Color("#d9a441"))
	gr.add_point(0.5, Color("#c9602b"))
	leaves.color_initial_ramp = gr
	lay.add_child(leaves)
	rain = CPUParticles2D.new()
	rain.amount = 320
	rain.lifetime = 1.4
	rain.preprocess = 1.4
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.direction = Vector2(-0.18, 1)
	rain.spread = 2.0
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 620.0
	rain.initial_velocity_max = 760.0
	rain.texture = TX["line"]
	rain.color = Color(1, 1, 1, 0.55)
	rain.emitting = false
	lay.add_child(rain)
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = th
	ui.add_child(root)
	joy_node = Node2D.new()
	root.add_child(joy_node)
	joy_node.draw.connect(draw_joy)
	hud = Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_constant_override("outline_size", 8)
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	root.add_child(hud)
	toast = Label.new()
	toast.anchor_left = 0.0
	toast.anchor_right = 1.0
	toast.offset_top = 170
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_constant_override("outline_size", 8)
	toast.add_theme_color_override("font_outline_color", Color.BLACK)
	toast.modulate.a = 0.0
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast)
	root.add_child(mk_btn("Menú", Control.PRESET_TOP_RIGHT, Vector4(-130, 14, -14, 78), open_menu))
	root.add_child(mk_btn("AGIR", Control.PRESET_BOTTOM_RIGHT, Vector4(-170, -330, -30, -190), act))
	root.add_child(mk_btn("Cambiar", Control.PRESET_BOTTOM_RIGHT, Vector4(-170, -176, -30, -112), next_item))
	hb = HBoxContainer.new()
	hb.anchor_left = 0.0
	hb.anchor_right = 1.0
	hb.anchor_top = 1.0
	hb.anchor_bottom = 1.0
	hb.offset_top = -92
	hb.offset_bottom = -14
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 6)
	root.add_child(hb)
	menu_p = PanelContainer.new()
	menu_p.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_p.offset_left = 16
	menu_p.offset_top = 60
	menu_p.offset_right = -16
	menu_p.offset_bottom = -60
	menu_p.visible = false
	root.add_child(menu_p)
	var vb := VBoxContainer.new()
	menu_p.add_child(vb)
	var top := HBoxContainer.new()
	coin_l = Label.new()
	coin_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(coin_l)
	var cl := Button.new()
	cl.text = "Cerrar"
	cl.pressed.connect(close_menu)
	top.add_child(cl)
	vb.add_child(top)
	var tabs := HBoxContainer.new()
	var tn := ["Semillas", "Vender", "Crear", "Zonas", "Juego"]
	for i in tn.size():
		var tb := Button.new()
		tb.text = tn[i]
		tb.add_theme_font_size_override("font_size", 20)
		tb.pressed.connect(set_tab.bind(i))
		tabs.add_child(tb)
	vb.add_child(tabs)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	menu_box = VBoxContainer.new()
	menu_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(menu_box)

func draw_joy() -> void:
	if joy_id == -1:
		return
	joy_node.draw_arc(joy_o, 40.0, 0.0, TAU, 32, Color(1, 1, 1, 0.35), 3.0)
	var d := (joy_p - joy_o).limit_length(40.0)
	joy_node.draw_circle(joy_o + d, 18.0, Color(1, 1, 1, 0.4))

func toast_msg(t: String) -> void:
	toast.text = t
	toast.modulate.a = 1.0
	if tw:
		tw.kill()
	tw = create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(toast, "modulate:a", 0.0, 0.4)

func mk_items() -> void:
	items = [{"k": "hoe", "ic": ICON_T[0], "q": 0}, {"k": "can", "ic": ICON_T[1], "q": 0}, {"k": "axe", "ic": ICON_T[2], "q": 0}, {"k": "pick", "ic": ICON_T[3], "q": 0}]
	for i in CR.size():
		if n("s%d" % i) > 0:
			items.append({"k": "seed", "id": i, "ic": CS[i][3], "q": n("s%d" % i)})
	for k in ["hive", "lamp", "spr"]:
		if n(k) > 0:
			items.append({"k": k, "ic": TX[k], "q": n(k)})
	if sel >= items.size():
		sel = 0
	hbuild()

func hbuild() -> void:
	for c in hb.get_children():
		c.queue_free()
	var st: int = maxi(0, mini(sel - 3, items.size() - 7))
	for j in range(st, mini(st + 7, items.size())):
		var it: Dictionary = items[j]
		var b := Button.new()
		b.custom_minimum_size = Vector2(66, 66)
		b.icon = it["ic"]
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if j == sel:
			b.add_theme_stylebox_override("normal", sb_sel)
			b.add_theme_stylebox_override("hover", sb_sel)
		b.pressed.connect(pick.bind(j))
		if it["q"] > 0:
			var l := Label.new()
			l.text = str(it["q"])
			l.add_theme_font_size_override("font_size", 18)
			l.add_theme_constant_override("outline_size", 6)
			l.add_theme_color_override("font_outline_color", Color.BLACK)
			l.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			l.offset_left = -30
			l.offset_top = -26
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(l)
		hb.add_child(b)

func pick(j: int) -> void:
	sel = j
	hbuild()

func next_item() -> void:
	sel = (sel + 1) % items.size()
	hbuild()

func open_menu() -> void:
	menu_open = true
	menu_p.visible = true
	joy_id = -1
	joy_node.queue_redraw()
	rm()

func close_menu() -> void:
	menu_open = false
	menu_p.visible = false

func set_tab(i: int) -> void:
	tab = i
	rm()

func row(text: String, btns: Array) -> void:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(190, 0)
	h.add_child(l)
	for bd in btns:
		var b := Button.new()
		b.text = bd[0]
		b.pressed.connect(bd[1])
		h.add_child(b)
	menu_box.add_child(h)

func rm() -> void:
	for c in menu_box.get_children():
		c.queue_free()
	coin_l.text = "Monedas: %d  Día %d" % [coins, day]
	if tab == 0:
		for i in CR.size():
			var d: Array = CR[i]
			if unl[d[7]]:
				row("%s  (tienes %d)\n%d días · vende %d%s" % [d[0], n("s%d" % i), d[1], d[3], " · rebrota" if "rg" in d[8] else ""], [["%d$" % d[2], buy.bind(i, 1)], ["x5", buy.bind(i, 5)]])
			else:
				row("[bloqueado] %s\nDesbloquea: %s" % [d[0], NAMES[d[7]]], [])
	elif tab == 1:
		var any := false
		for k in inv.keys():
			var p: int = price(k)
			if p > 0 and n(k) > 0:
				any = true
				row("%s x%d" % [item_name(k), n(k)], [["%d$" % (p * n(k)), sell_all]])
		if any:
			row("Vender todo", [["Vender", sell_all]])
		else:
			row("Nada que vender. Cosecha, tala árboles o rompe rocas.", [])
	elif tab == 2:
		for k in REC.keys():
			var cost := ""
			for m in REC[k].keys():
				cost += "%s %d  " % ["madera" if m == "wood" else "piedra", REC[k][m]]
			row("%s (tienes %d)\n%s" % [RN[k], n(k), cost], [["Crear", craft.bind(k)]])
	elif tab == 3:
		for z in 4:
			if unl[z]:
				row("%s: abierta" % NAMES[z], [])
			else:
				row("%s" % NAMES[z], [["%d$" % COST[z], unlock.bind(z)]])
	else:
		row("Dormir hasta mañana", [["Dormir", sleep_now]])
		row("Guardar partida", [["Guardar", save_game]])
		row("Nueva partida", [["Borrar", reset_game]])
		row("Azada prepara tierra, regadera riega, hacha tala, pico rompe rocas. AGIR cosecha lo maduro. La lluvia riega sola. De noche usa faroles. Los cultivos regados crecen al pasar el día.", [])

func item_name(k: String) -> String:
	if k == "wood":
		return "Madera"
	if k == "stone":
		return "Piedra"
	if k == "honey":
		return "Miel"
	return CR[int(k.substr(1))][0]

func price(k: String) -> int:
	if k.length() > 1 and k[0] == "c" and k.substr(1).is_valid_int():
		return CR[int(k.substr(1))][3]
	if k == "wood":
		return 4
	if k == "stone":
		return 5
	if k == "honey":
		return 45
	return 0

func buy(i: int, q: int) -> void:
	var c: int = CR[i][2] * q
	if coins < c:
		toast_msg("Faltan monedas")
		return
	coins -= c
	inv["s%d" % i] = n("s%d" % i) + q
	mk_items()
	rm()
	beep(660)

func sell_all() -> void:
	var t := 0
	for k in inv.keys():
		var p: int = price(k)
		if p > 0 and n(k) > 0:
			t += p * n(k)
			inv[k] = 0
	coins += t
	toast_msg("+%d monedas" % t)
	mk_items()
	rm()
	beep(990)

func craft(k: String) -> void:
	for m in REC[k].keys():
		if n(m) < REC[k][m]:
			toast_msg("Faltan materiales")
			return
	for m in REC[k].keys():
		inv[m] = n(m) - REC[k][m]
	inv[k] = n(k) + 1
	mk_items()
	rm()
	beep(520)

func unlock(z: int) -> void:
	if coins < COST[z]:
		toast_msg("Faltan monedas")
		return
	coins -= COST[z]
	unl[z] = true
	if locks.has(z):
		locks[z][0].queue_free()
		locks[z][1].queue_free()
		locks.erase(z)
	toast_msg("¡%s desbloqueada!" % NAMES[z])
	rm()
	beep(1200, 0.3)
	save_game()

func sleep_now() -> void:
	close_menu()
	new_day()
	time = 6.0

func reset_game() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	get_tree().reload_current_scene()

func beep(f: float, d: float = 0.08) -> void:
	var cnt := int(22050 * d)
	var data := PackedByteArray()
	data.resize(cnt * 2)
	for i in cnt:
		data.encode_s16(i * 2, int(sin(TAU * f * i / 22050.0) * 7000.0 * (1.0 - float(i) / cnt)))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = data
	snd.stream = w
	snd.play()

# ---------------- acciones ----------------
func target() -> Vector2i:
	var dv: Array = [Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]
	var p: Vector2 = player.position + dv[pdir] * 12.0 + Vector2(0, -4)
	return Vector2i(floori(p.x / 16.0), floori(p.y / 16.0))

func burst(pos: Vector2, col: Color, cnt: int = 8) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = cnt
	p.lifetime = 0.6
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 55.0
	p.gravity = Vector2(0, 140)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 2.5
	p.color = col
	p.z_index = 25
	world.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

func act() -> void:
	if menu_open:
		return
	var t := target()
	if t.x < 0 or t.y < 0 or t.x >= MW or t.y >= MH:
		return
	var i: int = t.y * MW + t.x
	if not unl[zone(t.x, t.y)]:
		toast_msg("Zona bloqueada: Menú > Zonas")
		return
	var o = objs.get(i)
	var p = plots.get(i)
	var c := Vector2(t.x * 16 + 8, t.y * 16 + 8)
	if p != null and p["c"] > 0 and stage(p) == 3:
		var id: int = p["c"] - 1
		inv["c%d" % id] = n("c%d" % id) + 1 + (1 if rng.randf() < 0.2 else 0)
		toast_msg("+ " + CR[id][0])
		burst(c, Color(CR[id][6]), 10)
		beep(880)
		if "rg" in CR[id][8]:
			p["d"] = CR[id][1] - 2
		else:
			p["c"] = 0
		refresh_plot(i)
		mk_items()
		return
	if o != null and o["t"] == "hive" and o.get("h", 0) > 0:
		inv["honey"] = n("honey") + o["h"]
		toast_msg("+%d miel" % o["h"])
		o["h"] = 0
		beep(700, 0.1)
		return
	if items.is_empty():
		return
	var it: Dictionary = items[sel]
	var k: String = it["k"]
	if k == "hoe":
		if o == null and p == null and tiles[i] == 0:
			plots[i] = {"w": 0, "c": 0, "d": 0, "node": null}
			soil_layer.queue_redraw()
			burst(c, Color("#7b5232"))
			beep(180, 0.08)
	elif k == "can":
		if p != null:
			p["w"] = 1
			soil_layer.queue_redraw()
			burst(c, Color("#6aa8e6"))
			beep(500, 0.06)
	elif k == "axe":
		if o != null and o["t"] == "tree":
			o["hp"] -= 1
			burst(c, Color("#8b5a2b"), 5)
			beep(140, 0.08)
			if o["hp"] <= 0:
				o["node"].queue_free()
				objs.erase(i)
				if not o.has("p"):
					removed[i] = true
				inv["wood"] = n("wood") + 3 + rng.randi() % 3
				toast_msg("Madera: %d" % n("wood"))
				mk_items()
	elif k == "pick":
		if o != null and o["t"] == "rock":
			o["hp"] -= 1
			burst(c, Color("#aaaaaa"), 5)
			beep(220, 0.08)
			if o["hp"] <= 0:
				o["node"].queue_free()
				objs.erase(i)
				removed[i] = true
				inv["stone"] = n("stone") + 2 + rng.randi() % 2
				toast_msg("Piedra: %d" % n("stone"))
				mk_items()
	elif k == "seed":
		if p != null and p["c"] == 0 and n("s%d" % it["id"]) > 0:
			p["c"] = it["id"] + 1
			p["d"] = 0
			inv["s%d" % it["id"]] = n("s%d" % it["id"]) - 1
			refresh_plot(i)
			beep(400, 0.07)
			mk_items()
	elif k == "hive" or k == "lamp" or k == "spr":
		if o == null and p == null and (tiles[i] == 0 or tiles[i] == 3) and n(k) > 0:
			objs[i] = {"t": k, "h": 0, "p": true}
			spawn_obj(i)
			inv[k] = n(k) - 1
			beep(300, 0.1)
			mk_items()

func new_weather() -> void:
	rain_day = randf() < 0.35
	rs = 6.0 + randf() * 8.0
	re = rs + 3.0 + randf() * 5.0

func new_day() -> void:
	day += 1
	for i in plots.keys():
		var p: Dictionary = plots[i]
		if p["c"] > 0 and p["w"] == 1:
			p["d"] += 1
		p["w"] = 0
	new_weather()
	for i in objs.keys():
		var o: Dictionary = objs[i]
		if o["t"] == "hive":
			o["h"] = mini(5, o.get("h", 0) + 1)
		elif o["t"] == "spr":
			var x: int = i % MW
			var y: int = i / MW
			for a in range(-1, 2):
				for b in range(-1, 2):
					var q = plots.get((y + b) * MW + x + a)
					if q != null:
						q["w"] = 1
	for i in plots.keys():
		refresh_plot(i)
	soil_layer.queue_redraw()
	toast_msg("Día %d" % day)
	save_game()

# ---------------- bucle ----------------
func solid(wx: float, wy: float) -> bool:
	var x := floori(wx / 16.0)
	var y := floori(wy / 16.0)
	if x < 0 or y < 0 or x >= MW or y >= MH:
		return true
	var i: int = y * MW + x
	if not unl[zone(x, y)]:
		return true
	if tiles[i] == 1:
		return true
	return objs.has(i)

func blocked(p: Vector2) -> bool:
	return solid(p.x - 4, p.y) or solid(p.x + 4, p.y) or solid(p.x - 4, p.y - 3) or solid(p.x + 4, p.y - 3)

func _input(e: InputEvent) -> void:
	if menu_open:
		return
	var vs := get_viewport().get_visible_rect().size
	if e is InputEventScreenTouch:
		if e.pressed:
			if joy_id == -1 and e.position.x < vs.x * 0.6 and e.position.y < vs.y - 120 and e.position.y > 90:
				joy_id = e.index
				joy_o = e.position
				joy_p = e.position
				joy_node.queue_redraw()
		elif e.index == joy_id:
			joy_id = -1
			joy_node.queue_redraw()
	elif e is InputEventScreenDrag and e.index == joy_id:
		joy_p = e.position
		joy_node.queue_redraw()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_SPACE:
		act()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()

func lighting() -> void:
	var h := time
	if h < 5.0 or h >= 21.0:
		nt = 1.0
	elif h < 7.0:
		nt = (7.0 - h) / 2.0
	elif h < 18.0:
		nt = 0.0
	else:
		nt = (h - 18.0) / 3.0
	var du := maxf(0.0, maxf(1.0 - absf(h - 18.6) / 1.8, 1.0 - absf(h - 6.0) / 1.2))
	var col := Color(1, 1, 1).lerp(Color(0.17, 0.22, 0.46), nt)
	col = col.lerp(Color(1.0, 0.7, 0.5), du * 0.6 * (1.0 - nt))
	col = col.lerp(col * Color(0.72, 0.78, 0.9), rn)
	mod.color = col
	var e := clampf(nt * 1.3 + rn * 0.5, 0.0, 1.3)
	for L in lamp_lights:
		L.energy = e * (0.92 + 0.08 * sin(T * 9.0 + L.global_position.x))
	plight.energy = clampf(nt * 1.0 + rn * 0.3, 0.0, 1.0)
	fireflies.emitting = nt > 0.3 and rn < 0.5
	var w := 0.6 + 0.4 * sin(T * 0.3) + rn * 0.8
	for m in mats:
		m.set_shader_parameter("wind", w)

func _process(dt: float) -> void:
	T += dt
	if not menu_open:
		step(dt)
	lighting()
	var vs := get_viewport().get_visible_rect().size
	rain.position = Vector2(vs.x * 0.5, -40)
	rain.emission_rect_extents = Vector2(vs.x * 0.5 + 140, 4)
	rain.emitting = rn > 0.05
	rain.modulate.a = rn
	leaves.position = vs * 0.5
	leaves.emission_rect_extents = vs * 0.5
	var t := target()
	cursor.position = Vector2(t.x * 16, t.y * 16)
	cursor.modulate.a = 0.55 + 0.35 * sin(T * 6.0)
	var hh := int(time)
	var mm := int((time - hh) * 6.0) * 10
	hud.text = "Día %d  %02d:%02d  %s\n%d monedas" % [day, hh, mm, "Lluvia" if raining else ("Noche" if nt > 0.5 else "Sol"), coins]

func step(dt: float) -> void:
	time += dt / 7.0
	if time >= 24.0:
		time -= 24.0
		new_day()
	raining = rain_day and time >= rs and time < re
	rn += ((1.0 if raining else 0.0) - rn) * minf(1.0, dt * 0.5)
	if rn > 0.5:
		var ch := false
		for i in plots.keys():
			if plots[i]["w"] == 0:
				plots[i]["w"] = 1
				ch = true
		if ch:
			soil_layer.queue_redraw()
	var mv := Vector2.ZERO
	if joy_id != -1:
		var dd := joy_p - joy_o
		var m := dd.length()
		if m > 6.0:
			mv = dd / m * minf(1.0, m / 36.0)
	mv += Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	moving = mv.length() > 0.1
	if moving:
		var v := mv.limit_length(1.0) * 46.0 * (0.9 if raining else 1.0) * dt
		var nx := player.position + Vector2(v.x, 0)
		if not blocked(nx):
			player.position = nx
		var ny := player.position + Vector2(0, v.y)
		if not blocked(ny):
			player.position = ny
		if absf(mv.x) > absf(mv.y):
			pdir = 2 if mv.x < 0 else 3
		else:
			pdir = 1 if mv.y < 0 else 0
	var fr := 0
	if moving:
		fr = 1 + int(T * 8.0) % 2
	player.texture = PT[pdir][fr]
	player.offset = Vector2(-8, -16 - (absf(sin(T * 10.0)) if moving else 0.0))
	var dc := player.position.distance_to(cat.position)
	cat.texture = CATT[1] if dc < 26.0 else CATT[0]
	if dc > 32.0:
		var nc := cat.position + (player.position - cat.position) / dc * 34.0 * dt
		if not solid(nc.x, cat.position.y):
			cat.position.x = nc.x
		if not solid(cat.position.x, nc.y):
			cat.position.y = nc.y
	cat.offset = Vector2(-7, -10)
	for b in bflies:
		var s: Sprite2D = b["n"]
		b["a"] += rng.randf_range(-1.0, 1.0) * dt * 10.0
		s.position += Vector2(cos(b["a"]), sin(b["a"])) * 16.0 * dt
		s.texture = b["t"][int(T * 10.0 + b["s"]) % 2]
		s.visible = nt < 0.5 and rn < 0.3
		if s.position.distance_to(player.position) > 180.0:
			s.position = player.position + Vector2(rng.randf_range(-90, 90), rng.randf_range(-130, 130))
	sv += dt
	if sv > 15.0:
		sv = 0.0
		save_game()

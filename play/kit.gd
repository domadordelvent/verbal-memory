extends RefCounted
## Local drawing primitives. No polling, input handlers or stimulus clocks.
const INK = Color("edf4fa")
const MUTED = Color("afc4d5")
const LINE = Color("395369")
const BLUE = Color("91c6ed")
const MINT = Color("87d9c9")
const ROSE = Color("f1aca8")
const PANEL = Color("1b3042")
const LOGO = preload("res://play/mark.svg")
const SCORE = preload("res://presentation/score.svg")
const HIT = preload("res://presentation/check.svg")
const MISS = preload("res://presentation/error.svg")
const STEP = preload("res://presentation/level.svg")

static func box(fill := PANEL, edge := LINE, radius := 16, depth := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	if depth:
		s.shadow_color = Color("091722a0")
		s.shadow_size = depth
		s.shadow_offset = Vector2(0,depth/2.0)
	return s

static func layer(parent: Control, height := 0, index := -1) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size.y = height
	parent.add_child(c)
	if index >= 0: parent.move_child(c,index)
	if not height: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.resized.connect(c.queue_redraw)
	return c

static func text(c: Control, value: String, x: float, y: float, px: int, tint := INK, width := -1.0):
	c.draw_string(c.get_theme_default_font(),Vector2(x,y),value,HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width,px,tint)

static func header(parent: Control, title: String, caption: String, index := 0) -> Control:
	var c := layer(parent,60,index)
	c.draw.connect(func():
		c.draw_style_box(box(Color("203e4a"),Color("345d66"),14),Rect2(0,3,54,54))
		c.draw_texture_rect(LOGO,Rect2(6,9,42,42),false,MINT)
		text(c,caption,70,19,13,MINT)
		text(c,title,69,48,25)
	)
	return c

static func metrics(c: Control, entries: Array):
	c.set_meta("entries",entries)
	if not c.has_meta("metrics"):
		c.set_meta("metrics",true)
		c.draw.connect(func(): _metrics(c,c.get_meta("entries")))
	c.queue_redraw()

static func _metrics(c: Control, entries: Array):
	var w := c.size.x / entries.size()
	c.draw_style_box(box(Color("1a2c3b"),Color("30485b"),14),Rect2(Vector2.ZERO,c.size))
	for i in entries.size():
		var entry: Array = entries[i]
		var x := w*i
		var y := c.size.y/2
		if i: c.draw_line(Vector2(x,12),Vector2(x,c.size.y-12),LINE)
		var icon: Texture2D = entry[0]
		var tint := MINT if icon == HIT else (ROSE if icon == MISS else BLUE)
		if icon == SCORE: tint = Color("ebcd93")
		c.draw_texture_rect(icon,Rect2(x+14,y-11,22,22),false,tint)
		text(c,entry[1],x+46,y-4,13,MUTED)
		text(c,str(entry[2]),x+46,y+18,18)

static func rail(c: Control, current: int, count: int, caption: String):
	c.set_meta("steps",[current,count,caption])
	if not c.has_meta("rail"):
		c.set_meta("rail",true)
		c.draw.connect(func():
			var state: Array = c.get_meta("steps")
			var n: int = state[1]
			var active: int = state[0]
			var y := c.size.y/2
			c.draw_texture_rect(STEP, Rect2(0,y-10,20,20),false,MINT)
			text(c,state[2],28,y+5,15)
			var pitch := (c.size.x-234)/maxi(1,n)
			for i in n:
				var color := MINT if i<active else LINE
				var gap := minf(6,pitch*0.2)
				c.draw_style_box(box(color,color,3),Rect2(150+i*pitch,y-3,pitch-gap,6))
			text(c,"%d / %d" % [active,n],c.size.x-80,y+5,15,MUTED,80)
		)
	c.queue_redraw()

static func card(button: Button, radius := 14):
	for state in ["normal","hover","pressed","disabled","focus"]:
		var fill: Color = {"normal":Color("23394c"),"hover":Color("2d4d61"),"pressed":Color("1e3244"),"disabled":Color("1a2d3e"),"focus":Color.TRANSPARENT}[state]
		var style := box(fill,BLUE if state in ["hover","focus"] else Color("476279"),radius,3 if state=="normal" else 0)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		button.add_theme_stylebox_override(state,style)

static func feedback(label: Label, correct: bool):
	var color := MINT if correct else ROSE
	label.add_theme_stylebox_override("normal",box(Color("1b403e" if correct else "452f3b"),color.darkened(0.45),12))
	label.add_theme_color_override("font_color",color)
	# Animate only the feedback after the response has been registered.
	var tween := label.create_tween()
	tween.tween_property(label,"self_modulate:a",1.0,0.14).from(0.58)

static func clear_feedback(label: Label):
	label.remove_theme_stylebox_override("normal")
	label.remove_theme_color_override("font_color")

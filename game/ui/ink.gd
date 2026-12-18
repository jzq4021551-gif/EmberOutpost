extends Control

## Coordinates are logical canvas pixels, at least 1600 x 900 under expand.
const CN := preload("res://ui/fonts/OutpostSC.ttf")
const DIGITS := preload("res://ui/fonts/BarlowCondensed-Bold.ttf")
const ORANGE := Color("ff783e")
const HOT := Color("ffae65")
const PAPER := Color("f4f1df")
const WHITE := Color("f3f7f7")
const MUTED := Color("a6b9be")
const DIM := Color("7f969d")
const COAL := Color("0a141b")
const SHADE := Color("081218dc")
const FAINT := Color("9dc5cd33")
const MINT := Color("69e4cf")
const RED := Color("ff583e")
const BLACK := Color("04090d")
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
var heavy: FontVariation
var normal: FontVariation
var display: FontVariation
var english: FontVariation
var width: float
var height: float
var center: Vector2

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	heavy = _typeface(820)
	normal = _typeface(540)
	display = _typeface(950)
	english = FontVariation.new()
	english.base_font = DIGITS
	english.spacing_glyph = 5

func _typeface(weight: int) -> FontVariation:
	var face := FontVariation.new()
	face.base_font = CN
	face.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):weight}
	return face

func canvas() -> void:
	width = size.x
	height = size.y
	center = size*.5

func rect(x: float, y: float, w: float, h: float, color: Color) -> void:
	if w>0 and h>0:
		draw_rect(Rect2(x,y,w,h),color)

func border(x: float, y: float, w: float, h: float, color: Color, weight := 1.0) -> void:
	draw_rect(Rect2(x,y,w,h),color,false,weight,true)

func gradient(area: Rect2, from: Color, to: Color, vertical := false) -> void:
	var a := area.position
	var c := area.end
	var colors := PackedColorArray([from,from,to,to] if vertical else [from,to,to,from])
	draw_polygon(PackedVector2Array([a,Vector2(c.x,a.y),c,Vector2(a.x,c.y)]),colors)

func poly(points: Array, tint: Color) -> void:
	var packed := PackedVector2Array()
	for i in range(0,points.size(),2):
		packed.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(packed,tint)

func line(x: float,y: float,u: float,v: float,c: Color,w := 1.0) -> void:
	draw_line(Vector2(x,y),Vector2(u,v),c,w,true)

func label(text: String, x: float, mid_y: float, px: int, color: Color=WHITE, font: Font=null, align:=LEFT, shadow := false) -> float:
	var face := normal if not font else font
	var extent := face.get_string_size(text,LEFT,-1,px).x
	if align==RIGHT:
		x -= extent
	elif align==CENTER:
		x -= extent*.5
	var point := Vector2(roundf(x),roundf(mid_y+(face.get_ascent(px)-face.get_descent(px))*.5))
	if shadow:
		draw_string(face,point+Vector2(1,2),text,LEFT,-1,px,Color(0,0,0,.67*color.a))
	draw_string(face,point,text,LEFT,-1,px,color)
	return extent

func number(text: String, x: float, y: float, px: int, tint:=WHITE, align:=LEFT, shadow:=false) -> float:
	return label(text,x,y,px,tint,DIGITS,align,shadow)

func cut_panel(x: float, y: float, w: float, h: float, tint: Color, cut := 12.0) -> void:
	poly([x,y, x+w,y, x+w,y+h-cut, x+w-cut,y+h, x,y+h],tint)

func keycap(key: String, x: float, mid_y: float, w: float, dark:=false, px:=18) -> void:
	var c := Color("1b2428") if dark else WHITE
	var h := float(px)+12
	rect(x,mid_y-h*.5,w,h,Color(0,0,0,.073 if dark else .34))
	border(x,mid_y-h*.5,w,h,Color(c,.59),1.5)
	var f: Font = DIGITS if key.is_valid_ascii_identifier() or key.is_valid_int() else heavy
	label(key,x+w*.5,mid_y,px,c,f,CENTER)

func mark(x: float,y: float,k: float,tint: Color) -> void:
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*k/44.0)
	poly([0,36,0,17,9,10,7,23,20,8,22,0,33,13,31,20,23,14,12,29,12,36],tint)
	poly([44,36,33,36,33,28,28,24,38,12,44,22],tint)
	poly([15,36,22,24,30,36],tint)
	rect(0,40,44,3,tint)
	draw_set_transform(Vector2.ZERO)

func icon(code: String, x: float, y: float, extent: float, c: Color) -> void:
	draw_set_transform(Vector2(x-extent*.5,y-extent*.5),0,Vector2.ONE*extent/24.0)
	match code:
		"survival","box":
			poly([1,6,5,3,19,3,23,6,23,10,14,10,14,8,10,8,10,10,1,10],c)
			poly([2,12,10,12,10,15,14,15,14,12,22,12,22,21,2,21],c)
			rect(11,9,2,5,c)
		"med":
			rect(2,6,20,15,c)
			border(8,3,8,4,c,1.8)
			rect(7,12,10,3,COAL)
			rect(10.5,8.5,3,10,COAL)
		"food":
			border(5,4,14,16,c,2)
			rect(3,2,18,2,c)
			rect(3,20,18,2,c)
			rect(5,7,14,10,c)
			poly([9,13,15,9,15,12,9,15],COAL)
		"metal":
			for i in 3:
				var dy := i*6
				poly([1,dy+7,6,dy+3,23,dy+3,18,dy+7],c)
		"chip":
			rect(5,5,14,14,c)
			border(9,9,6,6,COAL,1.8)
			for i in 3:
				rect(7+i*4,2,2,3,c)
				rect(7+i*4,19,2,3,c)
				rect(2,7+i*4,3,2,c)
				rect(19,7+i*4,3,2,c)
		"parts":
			poly([1,12,6.5,3,17.5,3,23,12,17.5,21,6.5,21],c)
			draw_circle(Vector2(12,12),4.7,COAL,true,-1,true)
		"sample":
			rect(6,1,12,3,c)
			rect(8,5,8,2,c)
			poly([8,7,16,7,20,11,20,22,4,22,4,11],c)
			poly([6,12,10,9,14,9,18,12,18,16,6,14],COAL)
		"start","resume","again":
			poly([2,3,7,3,14,12,7,21,2,21,9,12],c)
			poly([11,3,16,3,23,12,16,21,11,21,18,12],c)
		"settings":
			for i in 3:
				var ny := i*7+5
				var nx := 7 if i!=1 else 16
				line(1,ny,nx-3,ny,c,2)
				line(nx+3,ny,23,ny,c,2)
				draw_circle(Vector2(nx,ny),2.6,c,false,2,true)
		"exit","menu","back":
			line(13,3,4,3,c,2)
			line(4,2,4,22,c,2)
			line(4,21,13,21,c,2)
			line(9,12,22,12,c,2)
			line(16,6,22,12,c,2)
			line(16,18,22,12,c,2)
		"pin":
			draw_arc(Vector2(12,9),7.5,PI*.804,PI*2.196,36,c,2.35,true)
			line(5.8,13,12,22,c,2.3)
			line(18.2,13,12,22,c,2.3)
			draw_circle(Vector2(12,9),2.61,c,true,-1,true)
		"heart":
			poly([8,1,16,1,16,8,23,8,23,16,16,16,16,23,8,23,8,16,1,16,1,8,8,8],c)
		"clock":
			draw_circle(Vector2(12,12),9,c,false,2.1,true)
			line(12,5.5,12,12.2,c,2)
			line(11.6,11.8,16.2,14.4,c,2)
		"skull":
			poly([2,7,6,3,18,3,22,7,22,14,17,17,17,22,7,22,7,17,2,14],c)
			poly([5,9,11,11,9,14,6,14],COAL)
			poly([19,9,13,11,15,14,18,14],COAL)
			for j in 2:
				rect(9+j*4,18,1.7,5,COAL)
		"shield":
			poly([2,4,12,1,22,4,21,16,12,23,3,16],c)
			poly([4.4,5.5,12,3.4,19.6,5.5,19,14.9,12,20.5,5,14.9],COAL)
			poly([12,6,17,7.5,17,13.5,12,17.8,7,13.5,7,7.5],c)
		"target":
			draw_circle(Vector2(12,12),7.5,c,false,2,true)
			line(12,0,12,7,c,2)
			line(12,17,12,24,c,2)
			line(0,12,7,12,c,2)
			line(17,12,24,12,c,2)
		"ammo":
			for j in 3:
				var a := 2+j*7
				poly([a,18,a,7,a+2,3,a+4,7,a+4,18],c)
				rect(a,19,4,2,c)
		"down":
			poly([2,8,6,8,12,14,18,8,22,8,12,18],c)
		"left":
			line(15,4,7,12,c,2.6)
			line(7,12,15,20,c,2.6)
		"right":
			line(9,4,17,12,c,2.6)
			line(17,12,9,20,c,2.6)
	draw_set_transform(Vector2.ZERO)

func weapon_icon(slot: int,x: float,y: float,m: float,c: Color) -> void:
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*m)
	if slot==1:
		poly([0,10,5,10,5,11,19,11,19,7,48,7,48,5,54,5,55,7,70,7,70,9,84,9,84,6,103,6,103,21,99,21,85,15,70,15,76,26,68,26,62,15,56,15,51,27,41,25,45,15,21,15,20,14,5,14,5,15,0,15],c)
		poly([53,6,54,0,63,0,65,6],c)
	else:
		poly([43,5,44,2,49,2,50,5,89,5,89,2,94,2,94,5,100,5,100,15,94,15,99,30,85,30,81,16,64,16,64,13,43,13],c)
		line(68,14,72,21,c,2)
		line(72,21,84,21,c,2)
	draw_set_transform(Vector2.ZERO)

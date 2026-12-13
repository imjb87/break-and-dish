extends RefCounted
## Shared presentation tokens for every menu, drawer and dialog.
const SURFACE := Color("#15242e")
const RAISED := Color("#20323c")
const EDGE := Color("#40545f")
const PRIMARY := Color("#79dec0")
const PRIMARY_PRESSED := Color("#50b997")
const INK := Color("#eff6f8")
const MUTED := Color("#a9bac5")
const DANGER := Color("#ff7774")
const DANGER_SURFACE := Color("#513039")
const SCRIM := Color("#050c13")
const ENTER := 0.26
const EXIT := 0.18
const RADIUS := 18
const BUTTON_RADIUS := 11

static func advance(value: float, opening: bool, delta: float) -> float:
	return move_toward(value,1.0 if opening else 0.0,delta/(ENTER if opening else EXIT))

static func ease(value: float) -> float:
	return 1.0-pow(1.0-clampf(value,0.0,1.0),3.0)

static func panel(layer: CanvasItem,rect: Rect2,fill: Color,edge: Color,corner: int,alpha: float=1.0,weight: int=1) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(fill,fill.a*alpha)
	style.border_color = Color(edge,edge.a*alpha)
	style.set_border_width_all(weight)
	style.set_corner_radius_all(corner)
	style.anti_aliasing = true
	layer.draw_style_box(style,rect)

static func floating(layer: CanvasItem,rect: Rect2,alpha: float,corner: int=RADIUS) -> void:
	panel(layer,Rect2(rect.position+Vector2(0,7),rect.size),Color("#050b11"),Color.TRANSPARENT,corner,alpha*0.72,0)
	panel(layer,rect,SURFACE,EDGE,corner,alpha)

static func button(layer: CanvasItem,rect: Rect2,kind: String,pressed: bool,alpha: float=1.0) -> void:
	var fill := PRIMARY_PRESSED if pressed else PRIMARY
	var edge := fill
	if kind=="danger":
		fill = Color("#793c42") if pressed else DANGER_SURFACE
		edge = Color("#93616a")
	elif kind=="secondary":
		fill = Color("#2b4650") if pressed else RAISED
		edge = EDGE
	panel(layer,rect,fill,edge,BUTTON_RADIUS,alpha)

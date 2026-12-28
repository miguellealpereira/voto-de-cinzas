extends Control

signal travel(index: int)
signal waypoint(index: int)
signal quest(index: int)

var records: Dictionary = {}
var locations: Array = []
var _chronicles := false
const TITLES = [
	"Porto do Gelo", "Gruta dos Uivos", "Torre do Sol Branco",
	"Vila das Cordas", "Fenda do Vento", "Bastião das Penas",
	"Vila dos Espelhos", "Geodo das Vozes", "Paço de Quartzo",
	"Vila da Folha", "Toca das Raízes", "Corte dos Galhos",
	"Vila da Nascente", "Poço das Escamas", "Cidadela da Fonte",
	"Mercado de Sal", "Mina dos Exilados", "Fortim da Ampulheta",
	"Porto das Rãs", "Grota do Brejo", "Paço da Névoa",
	"Vila dos Fornos", "Furna da Tinta", "Muralha das Cartas",
	"Vila das Forjas", "Gruta do Fole", "Trono da Caldeira"
]
const BOSSES = [
	"Runa, a Loba Branca", "Ástrio, o Grifo", "Íria, a Aranha de Vidro",
	"Veral, o Cervo", "Sira, a Serpente", "O Escorpião de Sal",
	"Brol, o Sapo", "Nero, o Corvo", "Ordem, o Dragão"
]
const STORIES = [
	"Os barcos ficaram presos no gelo. Na neve, patas de lobo seguem os últimos passos das crianças.",
	"Há camas de pele entre os ossos. Uma mão pequena gravou na pedra: “Foi a loba que nos aqueceu.”",
	"Runa guardava o portão contra os caçadores. No alto, as crianças já adultas acendem um farol.",
	"Os exilados teciam pontes de corda. Uma noite, alguém cortou todas as travessias.",
	"Debaixo de uma asa petrificada, há uma ordem real: ninguém poderia deixar os picos.",
	"Ástrio levava os fugitivos nas costas. No último ninho repousa a chave das celas vazias.",
	"Cada família pagava ao rei um reflexo. Os espelhos vazios ainda guardam marcas de dedos.",
	"Íria teceu uma rede de quartzo. Quem encosta nela ouve a própria voz pedir socorro.",
	"O tear real tombou. Mil reflexos correram de volta aos espelhos, cada qual um dia mais velho.",
	"Na manhã do enterro do rei, cada caçador encontrou um broto crescendo dentro da aljava.",
	"Sob a mata, raízes entrelaçam as ossadas dos cervos. Uma delas abraça a coroa do rei.",
	"Veral deixou os chifres no trono. Na primavera, cada ponta deu uma árvore de folhas brancas.",
	"O poço secou no dia da coroação. Das casas vazias ainda se ouve o rumor de uma festa.",
	"Uma serpente trocou de pele sobre os canos. Sob as escamas, pedras reais desviavam a água.",
	"Sira soltou o último anel da comporta. A água volta à praça e leva os cálices da corte.",
	"Aqui se vendia uma hora de vida por um punhado de sal. Nenhum relógio marcava a mesma hora.",
	"Os mineiros esconderam areia nas botas. Grão por grão, roubaram o tempo de volta.",
	"O escorpião partiu o vidro da ampulheta. A primeira chuva em cem anos apagou as dívidas.",
	"Os barqueiros fugiram ao ouvir os mortos cantarem seus nomes embaixo dos barcos.",
	"As paredes devolvem cada som sete noites depois. No lodo repousa um coral de sinos.",
	"Brol calou seu canto. Sete noites depois, o pântano silenciou e uma barca voltou ao cais.",
	"Os fornos queimavam cartas proibidas. Um corvo salvava do fogo uma única palavra por noite.",
	"Na rocha negra, penas molhadas em fuligem escreveram centenas de nomes e uma só pergunta.",
	"“Quem voltará?” Nero abriu as asas. Das cinzas subiram cartas com o endereço de cada lar.",
	"A forja exigia um coração por inverno. No último ano, o ferreiro entregou um de bronze.",
	"O coração falso ainda pulsa na pedra. A cada batida, uma corrente se rompe dentro do vulcão.",
	"O dragão deixou o trono de ferro. Pela primeira vez, os ferreiros acendem o próprio fogo."
]
const TAB_MAP := Rect2(610,0,118,58)
const TAB_STORY := Rect2(739,0,176,58)
const KINDS := ["Cidade","Caverna","Castelo"]

var opened := false:
	set(value):
		opened = value
		queue_redraw()
var allowed := false:
	set(value):
		if value == allowed:
			return
		allowed = value
		if not allowed:
			opened = false
		queue_redraw()
var names: Array = []
var sites: Array = []
var visited: Array = []
var player := Vector2.ZERO
var selected: int = -1
var _terrain: ImageTexture

const GOLD := Color("dcb66d")
const INK := Color("0e1218")
const IVORY := Color("fff0cb")
const BLUE := Color("7bebff")
const MAP_KEY := Rect2(60,117,120,60)
const MAP := Rect2(0,0,570,570)
const CLOSE := Rect2(929,0,149,58)
const ROUTE := Rect2(630,359,448,73)
const TRAVEL := Rect2(630,451,448,73)
const COLORS := ["80939c","515e71","5c507e","254438","536441","aa7542","2a5653","504a52","773836"]
const REGIONS := ["Neve","Picos","Cristais","Floresta","Vale","Deserto","Pântano","Cinzas","Vulcão"]

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS

func _origin() -> Vector2:
	return (size - Vector2(1078,570)) * 0.5

func _point(p: Vector2) -> Vector2:
	return Vector2(285,285) + p*0.057

func _region(p: Vector2) -> int:
	return clampi(floori(p.x / 190),0,2) + 3*clampi(floori(p.y / 190),0,2)

func _toggle():
	if not opened and (selected < 0 or selected > 8):
		selected = _region(_point(player))
	opened = not opened

func read_chapter(index: int) -> void:
	if allowed and index >= 0 and index < TITLES.size():
		selected = floori(index / 3.0)
		_chronicles = true
		opened = true

func _press(p: Vector2):
	if CLOSE.has_point(p):
		opened = false
	elif TAB_MAP.has_point(p) or TAB_STORY.has_point(p):
		_chronicles = TAB_STORY.has_point(p)
		queue_redraw()
	elif MAP.has_point(p):
		selected = _region(p)
		for i in sites.size():
			if p.distance_to(_point(sites[i])) < 28:
				selected = i
				break
		queue_redraw()
	elif _chronicles:
		for kind in 3:
			var index := selected*3+kind
			if index >= 0 and index < locations.size() and _route_box(kind).has_point(p):
				opened = false
				quest.emit(index)
				return
	elif selected >= 0 and selected < sites.size():
		if ROUTE.has_point(p):
			opened = false
			waypoint.emit(selected)
		elif TRAVEL.has_point(p) and selected in visited:
			opened = false
			travel.emit(selected)

func _input(e: InputEvent):
	if not allowed:
		return
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_M or (opened and e.keycode == KEY_ESCAPE)):
		get_viewport().set_input_as_handled()
		_toggle()
		return
	if opened:
		get_viewport().set_input_as_handled()
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != -1):
		if not e.pressed:
			return
		if opened:
			_press(e.position - _origin())
		elif MAP_KEY.has_point(e.position):
			get_viewport().set_input_as_handled()
			_toggle()

func _terrain_texture() -> ImageTexture:
	var image := Image.create(288,288,false,Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 1648
	noise.frequency = 0.039
	noise.fractal_octaves = 4
	var palette := []
	for color in COLORS:
		palette.append(Color(color))
	for y in 288:
		for x in 288:
			var v := noise.get_noise_2d(x,y)
			var u := noise.get_noise_2d(y+510,x)
			var zone := clampi(floori((x+v*14)/96),0,2)+3*clampi(floori((y+u*14)/96),0,2)
			var base: Color = palette[zone]
			var c := base.darkened(clampf(0.15-v*0.79,0,0.57))
			if v > 0.22:
				c = base.lerp(IVORY, v*0.46)
			if absf(fmod(absf(v)*7,1)-0.5) < 0.045:
				c = c.darkened(0.24)
			if absf(u) < 0.029 and zone in [4,6,8]:
				c = Color("df7530") if zone == 8 else Color("34839a")
			image.set_pixel(x,y,c)
	return ImageTexture.create_from_image(image)

func _label(t: String, p: Vector2, px: int, color := IVORY, width := 460.0):
	var font := ThemeDB.fallback_font
	while px > 12 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > width:
		px -= 1
	p.x -= font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x * 0.5
	p.y += px*0.33
	draw_string_outline(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,INK)
	draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _diamond(p: Vector2, r: float, tint: Color):
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),tint)

func _button(rect: Rect2, title: String, enabled := true, accent := false):
	var rim := GOLD if enabled else Color("625c56")
	draw_rect(rect,Color("512523") if accent else Color("14181ef5"))
	draw_rect(rect,rim,false,2)
	draw_rect(rect.grow(-5),Color(rim,0.32),false,1)
	_label(title,rect.get_center(),21,IVORY if enabled else Color("a09b96"),rect.size.x-24)

func _symbol(i: int, p: Vector2, h: float):
	var c := Color(COLORS[i]).lightened(.48)
	var r := Vector2.RIGHT*h
	var u := Vector2.UP*h
	if i in [5,6]:
		draw_arc(p+u*0.3,h,-2.7,-0.4,14,c,1.6,true)
		draw_line(p-r,p+r,c,1.4)
	elif i == 2:
		_diamond(p,h,c)
		_diamond(p,h*.7,Color(COLORS[i]))
	elif i in [3,4]:
		draw_line(p-u*0.3,p+u,INK,2)
		for j in 2:
			var b := p+u*j*.45
			draw_colored_polygon(PackedVector2Array([b-r*.51,b+r*.51,b+u*.9]),Color("203328"))
			draw_line(b-r*.51,b+u*.9,c,1.2)
	else:
		draw_colored_polygon(PackedVector2Array([p-r,p+r,p+u]),INK)
		draw_colored_polygon(PackedVector2Array([p-r,p,p+u]),c)
		if i == 8:
			draw_line(p+u,p-r*.36,Color("ff773d"),2)

func _route_box(kind: int) -> Rect2:
	return Rect2(934,128+kind*160,144,59)

# Preserve complete words; fit three lines on the smallest landscape viewport.
func _lines(t: String, px: int) -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	for word in t.split(" "):
		var phrase := word if line.is_empty() else line+" "+word
		if ThemeDB.fallback_font.get_string_size(phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > 454:
			lines.append(line)
			line = word
		else:
			line = phrase
	lines.append(line)
	return lines

func _draw_chronicles():
	if selected < 0 or selected >= 9:
		_label("Selecione uma região no mapa.",Vector2(844,156),23)
		return
	var count := 0
	for kind in 3:
		if records.get(selected*3+kind,false):
			count += 1
	var region: String = str(names[selected]) if selected < names.size() else REGIONS[selected]
	_label(region+"   •   %d / 3" % count,Vector2(844,91),26,GOLD)
	for kind in 3:
		var index := selected*3+kind
		var done: bool = records.get(index,false)
		var available := index < locations.size()
		var box := _route_box(kind)
		var y := box.position.y
		draw_line(Vector2(610,y-11),Vector2(1078,y-11),Color(GOLD,0.55),1)
		var distance := ""
		if available:
			var meters := player.distance_to(locations[index])
			distance = "   •   "+("%.1f km" % (meters/1000.0) if meters>=1000 else "%d m" % roundi(meters))
		_label(KINDS[kind]+distance,Vector2(764,y+13),18,GOLD,300)
		_label(TITLES[index],Vector2(764,y+42),23,IVORY,304)
		_button(box,"MARCAR",available,true)
		var note: String = "Encontre este lugar para revelar o relato."
		if kind == 2:
			note = "Derrote "+BOSSES[selected]+" para revelar o desfecho."
		if done:
			note = STORIES[index]
		var px := 20
		var lines := _lines(note,px)
		while lines.size()>3 and px>15:
			px -= 1
			lines = _lines(note,px)
		for i in lines.size():
			_label(lines[i],Vector2(844,y+80+24*i),px,IVORY if done else Color("b3b4bc"),454)

func _draw():
	if not allowed:
		return
	if not opened:
		_button(MAP_KEY,"MAPA")
		return
	if _terrain == null:
		_terrain = _terrain_texture()
	draw_rect(Rect2(Vector2.ZERO,size),Color("070a10f4"))
	draw_set_transform(_origin())
	draw_texture_rect(_terrain,MAP,false)
	var random := RandomNumberGenerator.new()
	random.seed = 41
	for i in 9:
		var corner := Vector2(i%3,floori(i/3.0))*190
		for j in 14:
			var p := corner+Vector2(random.randf_range(19,171),random.randf_range(39,161))
			_symbol(i,p,random.randf_range(7,18))
		draw_rect(Rect2(corner,Vector2(190,190)),Color(GOLD,0.36),false,1)
		if i == selected:
			draw_rect(Rect2(corner,Vector2(190,190)).grow(-2),GOLD,false,3)
		_label(REGIONS[i],corner+Vector2(95,168),19)
		if _chronicles:
			for k in 3:
				var pin := corner+Vector2(74+k*21,19)
				_diamond(pin,8,INK)
				_diamond(pin,6,GOLD if records.get(i*3+k,false) else Color("636368"))
	draw_rect(MAP.grow(5),GOLD,false,2)
	_label("N",Vector2(285,-24),20,GOLD)
	var here := _point(player)
	var valid := selected >= 0 and selected < sites.size()
	if valid and not _chronicles:
		var target := _point(sites[selected])
		if here.distance_to(target)>2:
			draw_dashed_line(here,target,INK,5,8)
			draw_dashed_line(here,target,GOLD,2,8)
	for i in sites.size():
		var pos := _point(sites[i])
		if i == selected:
			draw_circle(pos,21,GOLD,false,2,true)
		_diamond(pos,17,INK)
		_diamond(pos,13,GOLD if i in visited else IVORY)
		_diamond(pos,7,Color("a54a26") if i in visited else INK)
	draw_circle(here,9,INK)
	draw_circle(here,6,BLUE)
	draw_circle(here,12,BLUE,false,1.6,true)
	_label("10 km",Vector2(285,596),17,GOLD)
	_button(CLOSE,"FECHAR")
	_button(TAB_MAP,"MAPA",true,not _chronicles)
	_button(TAB_STORY,"CRÔNICAS",true,_chronicles)
	if _chronicles:
		_draw_chronicles()
		return
	draw_line(Vector2(630,85),Vector2(1078,85),Color(GOLD,.6),1)
	if valid:
		var title: String = str(names[selected]) if selected < names.size() else REGIONS[selected]
		_label(title,Vector2(854,139),35)
		var meters := player.distance_to(sites[selected])
		var distance := "%.1f km" % (meters/1000.0) if meters>=1000 else "%d m" % roundi(meters)
		_label(REGIONS[selected]+"   •   "+distance,Vector2(854,193),22,GOLD)
		_label("Santuário visitado" if selected in visited else "Visite para liberar a viagem rápida.",Vector2(854,253),21)
	_label("Toque em uma região para selecioná-la.",Vector2(854,312),19)
	_button(ROUTE,"MARCAR NA BÚSSOLA",valid,true)
	_button(TRAVEL,"VIAGEM RÁPIDA",valid and selected in visited)
	draw_circle(Vector2(645,565),6,BLUE)
	_label("Você",Vector2(690,565),19)
	_diamond(Vector2(830,565),9,GOLD)
	_label("Santuários   %d / 9" % visited.size(),Vector2(957,565),19)

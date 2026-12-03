class_name RealmBackdrop
extends Node2D

const SETS := [["lab_far","lab_mid","lab_near"],["city_far","city_mid","city_near"],["lab_far","lab_mid","lab_near"],["cave_far","cave_mid"],["cave_far","cave_mid"],["foundry_far","foundry_mid","foundry_near"],["void_far","void_mid"],["void_far","void_mid"]]
var realm := 0
var scroll := 0.0
var clock := 0.0
var layers: Array[Texture2D] = []

func configure(index: int) -> void:
	realm=index
	layers.clear()
	for id: String in SETS[realm]:
		layers.append(load("res://assets/backgrounds/%s.png"%id))
	queue_redraw()

func _process(dt: float) -> void:
	clock+=dt
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("#101a27"))
	for i in layers.size():
		var tex:=layers[i]
		var factor:=maxf(1.5,360./tex.get_height()) if i==0 else 1.5
		var width:=roundf(tex.get_width()*factor)
		var height:=roundf(tex.get_height()*factor)
		var start:= -fposmod(scroll*[.09,.23,.42][i],width)
		var x:=start
		while x<640:
			draw_texture_rect(tex,Rect2(roundf(x),360-height,width,height),false,Color.WHITE)
			x+=width
	if realm>=6:
		var planet: Texture2D=preload("res://assets/backgrounds/planet.png")
		draw_texture_rect(planet,Rect2(450-fposmod(scroll*.08,220),68,86,86),false,Campaign.color(realm))
	draw_rect(Rect2(0,0,640,360),Color(.025,.05,.09,.31 if realm!=6 else .65))
	if realm in [2,4,7]:
		var tint:=Campaign.color(realm)
		tint.a=.09
		draw_rect(Rect2(0,0,640,360),tint)
	for i in 34:
		var px:=fposmod(i*91.7-scroll*.4+clock*(3+i%3),640)
		var py:=fposmod(279-i*41.2-clock*(1.6+i%5),340)
		draw_rect(Rect2(floorf(px),floorf(py),1,1),Color(.75,.93,.85,.22+.14*sin(clock+i)))
	draw_high_layers()
	draw_environment()

func draw_environment() -> void:
	match realm:
		0, 1, 2, 5:
			# Exhaust rises from fixed vents and scrolls with the near machinery.
			for vent in 4:
				var x := fposmod(vent*191-scroll*.42, 764)-62
				for puff in 5:
					var age := fmod(clock*.38 + puff*.2 + vent*.17, 1)
					var vapor := Color(.64,.79,.85,.12*(1-age))
					draw_circle(Vector2(x+sin(age*4+vent)*age*9,288-age*44).round(),2+age*5,vapor)
				var beacon := Color("#f7c48b") if fmod(clock+vent*.24,2.4)<.36 else Color("#78655c")
				draw_rect(Rect2(roundf(x)-1,290,3,2),beacon)
		3, 4:
			for drip in 6:
				var x := fposmod(drip*113-scroll*.23,668)-12
				var phase := fmod(clock*.45+drip*.37,1)
				if phase < .68:
					var y := 177+pow(phase/.68,2)*115
					draw_line(Vector2(x,y),Vector2(x,y+3),Color("#86d2d981"))
				else:
					var spread := (phase-.68)*26
					draw_line(Vector2(x-spread,295),Vector2(x+spread,295),Color(.56,.83,.86,.45*(1-(phase-.68)/.32)))
		6, 7:
			for shard in 8:
				var x := fposmod(shard*89-scroll*.16,682)-21
				var y := 98+fmod(shard*37,178)+sin(clock*.6+shard)*5
				draw_line(Vector2(x,y),Vector2(x+3,y-4),Color("#b3abd75b"),2)

func draw_high_layers() -> void:
	# Keep passing silhouettes above the playable corridor.
	for band in 2:
		for i in 4:
			var x := fposmod(i*193 - scroll*(.12+.16*band) + clock*(3+band*2), 772)-82
			var y := 84.0 + band*38 + sin(clock*.4+i)*2
			if realm in [0,1,2,5]:
				draw_line(Vector2(x-11,y-4),Vector2(x+11,y-4),Color("#687b883f"),1)
				draw_rect(Rect2(x-6,y-3,12,4),Color("#29384999"))
				draw_rect(Rect2(x+4,y,2,1),Color("#dcae81ac"))
			elif realm in [3,4]:
				draw_arc(Vector2(x,y),17,PI*1.1,PI*1.7,8,Color("#93c4bc29"),2)
			else:
				draw_line(Vector2(x,y),Vector2(x+8+band*5,y-4),Color("#c4c3e14a"),1)

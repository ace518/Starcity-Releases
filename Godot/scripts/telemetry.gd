extends Control
const Naming=preload("res://scripts/naming.gd")
# A single shared instrument texture, synchronized with every actual control in the city.
const LABEL=preload("res://assets/ui.tres")
const MONO=preload("res://assets/mono.tres")
const CYAN=Color("81e7ff")
const WHITE=Color("def8ff")
const GOLD=Color("ffcc79")
const GRID=Color("24516c")
const BLUE=Color("2687b6")
const DIM=Color("54879a")
const LABELS=["OUTPUT","CRYSTAL CHARGE","SHIELD","GATE LOCK","EFFICIENCY"]
var model
func line(p:Vector2,q:Vector2,c:Color,w=1.):
	draw_line(p,q,c,w,true)
func word(s:String,x:float,y:float,sz:int,c=WHITE,font=LABEL):
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)
func ring(p,r,c,w=1.,start=0.,end=TAU):
	draw_arc(p,r,start,end,96,c,w,true)
func _draw():
	if not is_instance_valid(model):return
	var v=model.metrics()
	var t:float=model.tick
	draw_rect(Rect2(0,0,840,480),Color("031421"))
	draw_rect(Rect2(5,5,830,470),GRID,false,3.)
	for i in 33:
		line(Vector2(10,17.+14*i),Vector2(830,17.+14*i),Color("082034"))
	word("S T A R   C I T Y",26,49,35,GOLD)
	word("POWER  /  SENSOR ARRAY",278,47,26,CYAN,MONO)
	var live=.6+.4*sin(t*4.)
	draw_circle(Vector2(722,36),6.,Color(.32,.98,1.,live))
	word("LIVE",747,44,23,WHITE,MONO)
	line(Vector2(20,68),Vector2(820,68),BLUE,2.)
	var p=Vector2(180,246)
	for r in [49,87,116,135]:
		ring(p,r,GRID,2.)
	for i in 72:
		var dir=Vector2.from_angle(i*TAU/72.)
		line(p+dir*119,p+dir*(134 if i%6==0 else 125),GOLD if i%6==0 else BLUE,2.)
	ring(p,110,CYAN,5.,t*.3,t*.3+3.7)
	ring(p,96,GOLD,4.,-t*.42,-t*.42+2.9)
	var spots=[]
	for j in 3:spots.append(p+Vector2.from_angle(TAU*j/3.-PI*.5)*65.)
	for j in 3:
		var linked=model.module_seated[j] and model.module_seated[(j+1)%3]
		line(spots[j],spots[(j+1)%3],CYAN if linked else GRID,5. if linked else 2.)
	for j in 3:
		var q:Vector2=spots[j]
		var seated=model.module_seated[j]
		var a=t*.17+TAU*j/3.
		draw_circle(q,21,GOLD if seated else Color("073655"))
		ring(q,22,GOLD if seated else GRID,2.6)
		if seated:ring(q,11,CYAN,4.,a,a+4.8)
		word(str(j+1),q.x-6,q.y+8,22,Color("031421") if seated else WHITE,MONO)
	draw_circle(p,10.,CYAN)
	word("%s  %d / 3"%[Naming.POWER_CAPS,model.module_count()],40,431,22,GOLD,MONO)
	word("POWER %d%%"%model.power_pct(),40,455,22,GOLD,MONO)
	for j in 5:
		var y=87+j*73
		var c=GOLD if j==3 else CYAN
		draw_rect(Rect2(344,y,456,62),Color(.06,.22,.31,.61))
		draw_rect(Rect2(344,y,5,62),c)
		word(LABELS[j],367,y+40,27,WHITE)
		word(v[j],584,y+41,29,c,MONO)
		for k in 23:
			if k<19+int(sin(j+t)*2.):
				draw_rect(Rect2(365+k*7.1,y+50,5.,3.),BLUE)
		for k in 4:
			var h=sin(t*1.8+j+k)*5.+11.
			draw_rect(Rect2(768+k*6.,y+38-h,3.,h),c)
	line(Vector2(26,455),Vector2(807,455),BLUE,2.)

extends "res://finds/margin.gd"
## Older rooms acquire a second reading. Nothing here changes an ending,
## a regional outcome, the lifespan of a span or an original fruit index.
var id := ""
var key := ""
var site:Node3D
var lamp:OmniLight3D
var playing := -1.0
var echo := -1
var crossings := 0
var prints := []

func build() -> void:
	match w.room:
		"tombs":
			if not owns("clasp"):
				return
			w.bank(Vector3(-7.94,1.14,-11),Vector2(3.6,3.7))
			w.bank(Vector3(-10.4,2.22,-15.8),Vector2(4.2,4.8))
			place("clasp","fruit_dark",Vector3(-10.4,2.22,-16.4),"Press the clasp into the scratches")
		"bridge":
			if not owns("score") or not w.f.get("cinder_following",false):
				return
			place("score","bell",Vector3(-4.55,0,-3.2),"Listen for the fourth note")
			for span in w.chapter.spans:
				mark(span.body.position,1.32)
		"pear":
			if owns("hem") and w.f.get("cinder_following",false):
				place("hem","mirror",Vector3(7.8,0,-30),"Lay the instructions against the glass")
		"conservatory":
			if owns("measure"):
				place("measure","coat",Vector3(-8.85,0,-2.35),"Measure the height of the hook")
		_:
			water()

func water() -> void:
	match w.room:
		"nave":
			if owns("tongue"):
				# Start at the high perch and double back over the hour bell.
				w.bank(Vector3(5,10.1,-41.5),Vector2(3.76,3.7))
				w.bank(Vector3(7.6,11.35,-36.5),Vector2(4.15,4.2))
				place("tongue","bell",Vector3(7.75,11.35,-36.5),"Ring the hour on the other bank")
		"loft":
			if owns("steps"):
				for i in 4:
					var at := Vector3(-5.64+(i%2)*1.3,0,-43.1-i*2.54)
					var track = w.prop("footprints",at+Vector3.UP*0.045,1.1)
					track.rotation.x = -PI/2
					prints.append(track)
				place("steps","cage",Vector3(-5.6,0,-53.33),"Compare the heel prints")
		"choir":
			if owns("shoe") and w.f.get("aviary_sung",false):
				place("shoe","pane_name",Vector3(-5.6,3.9,-59),"Give the choir a step instead of a word")

func place(item:String,kind:String,at:Vector3,prompt:String) -> void:
	id = item
	key = "trace_"+id
	mark(at,1.03)
	site = w.prop(kind,at,1.84)
	lamp = w.light(at+Vector3(0,1.06,0.61),"ffcc88",1.1,4.5)
	w.ask(site,prompt,listen,2.05)

func listen() -> void:
	if not w.f.get(key,false) and id=="score" and crossings!=7:
		w.note("Step on a brass flower in the middle of each span.   %d / 3"%String.num_int64(crossings,2).count("1"))
		return
	if not w.f.get(key,false) and id=="steps" and crossings!=prints.size():
		w.note("Follow the small footsteps from the near edge of this bank.")
		return
	playing = 0
	echo = -1
	var lines:Array = [Pockets.TRACES[id][1]]
	match id:
		"clasp": lines.push_front("The brass comes away with the mark that was missing.")
		"hem": lines.append(["Cinder","Will you hold it there a little longer?"])
		"measure":
			lines.push_front(["Maren","I used to stand you on a book."])
			site.position.y = -0.09
		"shoe":
			lines.push_front("A single footstep carries all the way to the high door." if w.f.get("aviary_true",false) else "A foot comes down. Nothing comes back.")
	w.set_flag(key)
	w.sound("pane_listen",site.position)
	w.say(lines,site.position+Vector3.UP)

func retry() -> void:
	crossings = 0
	playing = -1.0

func tick(dt:float) -> void:
	if not site:
		return
	if id=="steps" and crossings<prints.size() and not w.f.get(key,false):
		var track:Node3D = prints[crossings]
		if w.near(track.position,0.95) and w.p.is_on_floor():
			w.sound("splash",track.position)
			w.art.charge(track,1)
			crossings += 1
		elif w.near(track.position,4.6):
			w.hint("Step where the salt remembers   ·   %d / 4"%crossings)
	if id=="score" and not w.f.get(key,false):
		for i in 3:
			var at:Vector3 = w.chapter.spans[i].body.position
			if not (crossings & (1<<i)) and w.p.is_on_floor() and w.near(at,1.48):
				crossings |= 1<<i
				w.sound(["bell","verger_bell","mirror"][i],at)
				w.foes.fx.burst(at+Vector3.UP*0.24,w.foes.fx.GOLD,0.47)
	if playing<0:
		return
	playing += dt
	var beat := int(playing/0.58)
	if beat!=echo and beat<4:
		echo = beat
		w.sound(["verger_bell","mirror","bell","calm"][beat],site.position)
	lamp.light_energy = 1.1+1.36*sin(PI*fposmod(playing,0.58)/0.58)
	if playing>2.32:
		playing = -1.0
		lamp.light_energy = 1.1

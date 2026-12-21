extends RefCounted
const N=preload("res://scripts/narrative.gd")
static func data() -> Dictionary:return N.read("story")
static func chapter(night: int) -> Dictionary:return data().chapters[night-1]
static func decorate(guests: Array, night: int, seed_value: int) -> void:
	var choices=[]
	for i in range(guests.size()):
		if not guests[i].returning:choices.append(i)
	if choices.is_empty():return
	var at=choices[N.rng_for(seed_value,20).randi_range(0,choices.size()-1)]
	var g: Dictionary=guests[at]
	var c=chapter(night)
	g["story_id"]=c.id
	g.opener={"id":c.id,"text":c.opening,"followup":c.followup,"tone":"normal"}
	g.opening=c.opening
	g.opening_followup=c.followup
	g.answers["心情"]=c.followup
static func is_question(question: String) -> bool:
	# Match the offline priority: inspection questions never collect story clues.
	for word in ["鏡","倒影","衣服","頭髮","長相","燈","鈴","檢查","影子","眼睛","異常"]:
		if word in question:return false
	for word in ["307","那封信","夜班員","剛才","開場","意思","怎麼了"]:
		if word in question:return true
	return false
static func epilogue(journal: Array, ending: String) -> String:
	return (data().ending_complete if journal.size()==data().chapters.size() else data().ending_incomplete)+"\n\n"+data().outcomes[ending]

extends SceneTree
const View=preload("res://experiments/chain_lab/enemy_presentation.gd")
var checks: Array=[]
var failures: Array=[]
func check(ok: bool,message: String) -> void:
 if ok:checks.append(message)
 else:failures.append(message)
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var game=load("res://experiments/chain_lab/main.tscn").instantiate();game.persist_book=false;game.persist_run=false;root.add_child(game);current_scene=game;game.set_process(false);game.set_physics_process(false);game.load_enemy_drill(true)
 var actors: Array=game.enemies.get_children()
 for e in actors:
  e.set_physics_process(false)
  if e.kind in [2,3,4]:e.tactical_clock=0;e.advance_tactics(0.01,200)
  if e.kind==3:e.advance_attack(0.01,200)
 await process_frame
 check(actors.size()==40 and actors.all(func(e):return e.get_child_count()==1),"forty real animated enemies have no per-enemy Label nodes")
 var timers: Array=actors.map(func(e):return [e.hp,e.ranged_warning,e.telegraph,e.haste])
 # Reproduce nearly equal countdowns using three real shamans; restore their timers afterwards.
 var shamans: Array=actors.filter(func(e):return e.kind==3).slice(0,3)
 var saved_warnings: Array=shamans.map(func(e):return [e.ranged_warning,e.telegraph])
 for i in shamans.size():shamans[i].ranged_warning=0.5+(2-i)*0.000004;shamans[i].telegraph=0
 var soonest_ids: Array=[shamans[2].entity_id,shamans[1].entity_id,shamans[0].entity_id]
 for order in [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]:
  var shuffled: Array=order.map(func(i):return shamans[i])
  check(View.threats(shuffled).map(func(row):return row.id)==soonest_ids,"nearly equal warning timers preserve earliest-first order for input "+str(order))
 for actor in shamans:actor.ranged_warning=0.5
 var tied_ids: Array=shamans.map(func(e):return e.entity_id)
 for order in [[0,1,2],[2,1,0]]:
  check(View.threats(order.map(func(i):return shamans[i])).map(func(row):return row.id)==tied_ids,"exact timer ties use stable entity IDs for input "+str(order))
 shamans[0].telegraph=0.5
 var dual_warning:=View.threats([shamans[0]])
 check(dual_warning.size()==2 and dual_warning[0].key=="靈彈" and dual_warning[1].key!="靈彈","same-actor exact ties keep the ranged warning before its simultaneous tactic")
 for i in shamans.size():shamans[i].ranged_warning=saved_warnings[i][0];shamans[i].telegraph=saved_warnings[i][1]
 var text:=View.summary(actors)
 check("靈彈 ×8" in text and "另 8 項蓄力" in text,"HUD accounts for both simultaneous attacks and support without losing fourth category")
 check(View.seconds(0.001)=="0.1" and View.seconds(0.71)=="0.8","active warning never formats as zero seconds")
 var urgent:=View.threats(actors)
 check(View.summary_threats(urgent)==text,"shared threat snapshot preserves exact simultaneous-attack HUD summary")
 check(View.summary_threats([])==View.summary([]),"empty shared snapshot clears the HUD without stale warnings")
 var candidates: Array=View.candidates_for(actors,urgent)
 check(candidates.map(func(row):return row.id)==legacy_candidates(actors,urgent).map(func(row):return row.id),"indexed candidates preserve legacy warning and idle actor order")
 check(candidates.filter(func(row):return row.id==actors[2].entity_id).size()==1,"simultaneous warnings still use the first urgent entry for one physical enemy")
 var crowded: Array=[]
 for repeat_index in range(32):crowded.append_array(actors)
 crowded.append(null)
 var crowded_urgent:=View.threats(crowded)
 var legacy: Array=legacy_candidates(crowded,crowded_urgent)
 check(View.candidates_for(crowded,crowded_urgent).map(func(row):return [row.id,row.key,row.left])==legacy.map(func(row):return [row.id,row.key,row.left]),"1280 actor references plus invalid entry preserve exact candidate identity, warning and time")
 check(View.candidates_for([],[]).is_empty(),"empty battle has no stale candidate IDs")
 var overlay: Control=game.enemy_presentation
 for box in [Rect2(0,0,1280,720),Rect2(0,0,820,1180),Rect2(40,270,1200,260)]:
  overlay.update_actors(actors,box)
  var original_placements: Array=overlay.placed.duplicate(true)
  var original_texts: Array=overlay.labels.map(func(l):return l.text)
  overlay.update_threats(actors,box,urgent)
  check(overlay.placed==original_placements and overlay.labels.map(func(l):return l.text)==original_texts,"shared snapshot preserves exact label rectangles, identity, anchors and text for "+str(box))
  check(overlay.labels.size()==6 and overlay.placed.size()<=6 and (overlay.placed.size()>0 if box.position==Vector2.ZERO else true),"bounded visible label pool for viewport "+str(box))
  for i in overlay.placed.size():
   check(overlay.labels[i].get_rect()==overlay.placed[i].rect,"real Control rectangle matches collision placement")
   var shown: Dictionary=overlay.placed[i];var actor: Node2D=actors.filter(func(e):return e.entity_id==shown.id)[0]
   var legacy_role: String={2:"護甲",3:"薩滿",4:"精英"}.get(actor.kind,"敵人")
   var legacy_text:=legacy_role
   if not shown.key.is_empty():
    var warning: Dictionary=urgent.filter(func(row):return row.id==shown.id and row.key==shown.key)[0]
    legacy_text+="｜%s %s 秒" % [warning.key,View.seconds(warning.left)]
   check(overlay.labels[i].text==legacy_text,"placed label preserves legacy role and exact countdown formatting")
  check(overlay.placed.filter(func(p):return p.key=="靈彈").size()<=2,"same attack shows at most two representative labels")
  var ids: Array=[]
  for row in overlay.placed:
   check(box.encloses(row.rect),"label stays inside permitted battle rectangle")
   check(row.id not in ids,"one enemy never takes two labels for simultaneous warnings");ids.append(row.id)
   for other in overlay.placed:
    if row.id!=other.id:check(not row.rect.intersects(other.rect),"actual placed rectangles never overlap")
  check(overlay.trials<=actors.size()*9,"placement search remains bounded for forty actors")
 var writes: int=overlay.text_writes;overlay.update_actors(actors,Rect2(40,270,1200,260));check(overlay.text_writes==writes,"identical paused state does not rewrite label text")
 # Observe actual Control visibility events, rather than a synthetic work counter.
 overlay.update_actors(actors,Rect2(0,0,1280,720))
 var draws: Array=[];overlay.draw.connect(func():draws.append(true))
 await process_frame;await process_frame;draws.clear()
 var events: Array=[]
 for l in overlay.labels:l.visibility_changed.connect(func():events.append(true))
 var stable_rects: Array=overlay.placed.map(func(row):return row.rect)
 var stable_count: int=overlay.placed.size()
 for repeat_index in range(25):overlay.update_actors(actors,Rect2(0,0,1280,720))
 check(stable_count>0 and events.is_empty() and overlay.placed.map(func(row):return row.rect)==stable_rects,"25 identical refreshes preserve placements without hide/show events")
 await process_frame;await process_frame
 check(draws.is_empty(),"25 identical refreshes issue no actual CanvasItem draw events")
 var moving: Node2D=actors.filter(func(e):return e.entity_id==overlay.placed[0].id)[0]
 var before_move:=moving.position;moving.position+=Vector2(1,0)
 overlay.update_actors(actors,Rect2(0,0,1280,720));await process_frame;await process_frame
 check(not draws.is_empty(),"moving a real displayed enemy redraws its connector")
 moving.position=before_move;overlay.update_actors(actors,Rect2(0,0,1280,720));await process_frame;await process_frame;draws.clear()
 overlay.update_actors([],Rect2(0,0,1280,720))
 await process_frame;await process_frame
 check(not draws.is_empty(),"removing the last connector issues a draw to clear it")
 check(events.size()==stable_count and overlay.labels.all(func(l):return not l.visible) and overlay.placed.is_empty(),"empty battle hides each formerly visible label once")
 events.clear();draws.clear();overlay.update_actors([],Rect2(0,0,1280,720))
 await process_frame;await process_frame
 check(draws.is_empty(),"repeated empty battle does not redraw cleared connectors")
 check(events.is_empty(),"repeated empty battle does not toggle labels")
 overlay.update_actors(actors,Rect2(0,0,1280,720))
 check(events.size()==stable_count and overlay.labels.filter(func(l):return l.visible).size()==stable_count,"warnings return using the existing label pool")
 events.clear()
 overlay.update_actors(actors,Rect2(0,0,100,20));check(overlay.placed.is_empty(),"too-small viewport safely hides world labels while HUD remains separate")
 check(events.size()==stable_count and overlay.labels.all(func(l):return not l.visible),"too-small viewport hides every previously visible label exactly once")
 events.clear();overlay.update_actors(actors,Rect2(0,0,100,20))
 check(events.is_empty(),"repeated too-small viewport leaves labels hidden")
 var offscreen_writes: int=overlay.text_writes
 overlay.update_actors(actors,Rect2(-5000,-5000,1280,720))
 check(overlay.placed.is_empty() and overlay.text_writes==offscreen_writes,"fully offscreen candidates leave the label pool and its text unchanged")
 check(actors.map(func(e):return [e.hp,e.ranged_warning,e.telegraph,e.haste])==timers,"presentation never mutates real HP, attack timers, support timers or movement status")
 var dying: Node2D=actors[2];check(View.threats(actors).any(func(row):return row.id==dying.entity_id),"dead-actor fixture starts with a real pending warning")
 dying.dead=true;var rows:=View.threats(actors);check(not rows.any(func(row):return row.id==dying.entity_id),"dead actor does not keep a warning")
 game.queue_free();await process_frame
 print("READABILITY_RESULT "+JSON.stringify({"checks":checks,"failures":failures}));quit(0 if failures.is_empty() else 1)

func legacy_candidates(actors: Array,urgent: Array) -> Array:
 # Frozen pre-optimization behavior: compare ordering, not implementation details.
 var candidates: Array=[];var listed: Array=[]
 for row in urgent:
  if row.id not in listed:candidates.append(row);listed.append(row.id)
 for e in actors:
  if not is_instance_valid(e) or e.dead or not ("ranged_warning" in e) or e.kind not in [2,3,4]:continue
  if urgent.any(func(row):return row.id==e.entity_id):continue
  candidates.append({"id":e.entity_id,"key":"","left":0.0,"actor":e})
 return candidates

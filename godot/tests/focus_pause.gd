extends SceneTree
class RootProbe extends Node:
 var frames:=0
 var steps:=0
 func _process(_delta: float) -> void:frames+=1
 func _physics_process(_delta: float) -> void:steps+=1

var checks: Array=[]
var failures: Array=[]
func check(ok: bool,message: String) -> void:
 if ok:checks.append(message)
 else:failures.append(message)
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var game=load("res://experiments/chain_lab/main.tscn").instantiate();game.persist_book=false;game.persist_run=false;root.add_child(game);current_scene=game;game.set_process(false);game.set_physics_process(false)
 await process_frame
 var controller: Node=game.get_node("FocusPauseController")
 for notification in [Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT,Node.NOTIFICATION_APPLICATION_FOCUS_OUT,Node.NOTIFICATION_APPLICATION_PAUSED]:
  game.user_paused=false;game.buttons.Pause.text="暫停"
  var before: Dictionary=game.checkpoint_store.capture(game)
  controller.notification(notification);game._process(0)
  check(game.user_paused and game.buttons.Pause.text=="繼續" and game.enemies.process_mode==Node.PROCESS_MODE_DISABLED,"interruption pauses active battle and updates its real control: "+str(notification))
  var clock: float=game.combat_seconds;var casts: int=game.chain.casts;var hp: float=game.tower.hp
  game._physics_process(1.0)
  check(game.combat_seconds==clock and game.chain.casts==casts and game.tower.hp==hp,"paused interruption freezes real combat clock, casts and health: "+str(notification))
  controller.notification(notification);controller.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
  check(game.user_paused,"duplicate interruption or focus return never unpauses: "+str(notification))
  game.buttons.Pause.pressed.emit();game._process(0)
  check(not game.user_paused and game.buttons.Pause.text=="暫停" and game.checkpoint_store.capture(game)==before,"deliberate continue restores controls without changing inventory, graph, RNG or save snapshot: "+str(notification))
 for blocked in ["edit_open","growth_open","resume_pending","over"]:
  game.set(blocked,true);controller.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
  check(not game.user_paused,"interruption does not change modal or completed state: "+blocked)
  game.set(blocked,false)
 game.rewards.pending=1;controller.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 check(not game.user_paused and game.rewards.pending==1,"reward interruption neither adds a manual pause nor consumes an offer")
 game.rewards.pending=0;game.user_paused=true;controller.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 check(game.user_paused,"existing manual pause stays paused")
 game.user_paused=false
 var roots: Array=[game.enemies,game.shots,game.fx,game.drops,game.guardians]
 var probes: Array=[]
 for actor_root in roots:
  var probe:=RootProbe.new();actor_root.add_child(probe);probes.append(probe)
 for blocked in ["user_paused","edit_open","growth_open","resume_pending","over","reward"]:
  if blocked=="reward":game.rewards.pending=1
  else:game.set(blocked,true)
  game._process(0)
  for i in 2:await physics_frame
  var frozen_ticks: Array=probes.map(func(p):return [p.frames,p.steps])
  for i in 3:await physics_frame
  check(probes.map(func(p):return [p.frames,p.steps])==frozen_ticks and roots.all(func(n):return n.process_mode==Node.PROCESS_MODE_DISABLED),"all five actual actor subtrees stop process and physics in "+blocked)
  if blocked=="reward":game.rewards.pending=0
  else:game.set(blocked,false)
  game._process(0)
  for i in 3:await physics_frame
  var advanced:=true
  for i in probes.size():advanced=advanced and probes[i].frames>frozen_ticks[i][0] and probes[i].steps>frozen_ticks[i][1]
  check(advanced and roots.all(func(n):return n.process_mode==Node.PROCESS_MODE_INHERIT),"all five actor subtrees resume process and physics after "+blocked)
 game.user_paused=true;game.edit_open=true;game._process(0)
 game.user_paused=false;game._process(0)
 check(roots.all(func(n):return n.process_mode==Node.PROCESS_MODE_DISABLED),"closing one overlapping freeze reason never resumes actors while another remains")
 game.edit_open=false;game._process(0)
 check(roots.all(func(n):return n.process_mode==Node.PROCESS_MODE_INHERIT),"clearing the final freeze reason restores all actor roots")
 game.queue_free();await process_frame
 print("FOCUSPAUSE_RESULT "+JSON.stringify({"checks":checks,"failures":failures}));quit(0 if failures.is_empty() else 1)

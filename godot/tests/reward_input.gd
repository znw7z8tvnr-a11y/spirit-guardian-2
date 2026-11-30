extends SceneTree
class CountingRewardView extends "res://experiments/chain_lab/reward_view.gd":
 var description_calls:=0
 func description(item: Dictionary) -> String:
  description_calls+=1
  return super.description(item)
var checks: Array=[]
var failures: Array=[]
func check(ok: bool,message: String) -> void:
 if ok:checks.append(message)
 else:failures.append(message)
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var rewards=load("res://experiments/chain_lab/rewards.gd").new();root.add_child(rewards);rewards.rng.seed=12032
 var view=CountingRewardView.new();root.add_child(view);view.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT);view.size=Vector2(1000,300);view.bind(rewards)
 check(not view.activate(0),"hidden reward panel rejects stale input")
 rewards.complete_wave(15,true)
 if rewards.pending<2:rewards.pending=2
 await process_frame;await process_frame;await process_frame
 view.scroll.scroll_vertical=120
 var reading_scroll: int=view.scroll.scroll_vertical
 check(reading_scroll>0,"short reward viewport has a real scrollable reading position")
 var gesture_pending: int=rewards.pending;var gesture_rng: int=rewards.rng.state
 view.scroll.scroll_vertical=0
 var touch:=InputEventScreenTouch.new();touch.index=0;touch.pressed=true;touch.position=view.scroll.get_global_rect().get_center();view._input(touch)
 check(view.drag_finger==0 and not view.dragging_rewards,"tracking a stationary reward finger is not a drag")
 var drag:=InputEventScreenDrag.new();drag.index=1;drag.position=touch.position+Vector2(0,-50);drag.relative=Vector2(0,-50);view._input(drag)
 check(view.scroll.scroll_vertical==0,"second finger cannot take over reward scrolling")
 drag.index=0;drag.position=touch.position+Vector2(0,-5);drag.relative=Vector2(0,-5);view._input(drag)
 check(not view.dragging_rewards and view.scroll.scroll_vertical==0,"reward touch deadzone preserves a deliberate tap")
 drag.position=touch.position+Vector2(0,-50);drag.relative=Vector2(0,-45);view._input(drag)
 check(view.dragging_rewards and view.scroll.scroll_vertical>0 and not view.activate(-1) and not view.activate(1),"reward drag scrolls without choosing or refreshing")
 var fine_start: int=view.scroll.scroll_vertical;drag.relative=Vector2(0,-0.25)
 for sample_index in range(4):view._input(drag)
 check(view.scroll.scroll_vertical==fine_start+1,"reward drag preserves four quarter-pixel movements")
 touch.pressed=false;view._input(touch)
 check(view.drag_finger== -1 and not view.dragging_rewards,"reward release clears gesture ownership")
 for direction in [Vector2(50,0),Vector2(-50,0),Vector2(10,10)]:
  touch.pressed=true;view._input(touch)
  var before_direction: int=view.scroll.scroll_vertical
  drag.position=touch.position+direction;drag.relative=direction;view._input(drag)
  check(view.dragging_rewards and not view.activate(0) and not view.activate(-1) and (view.scroll.scroll_vertical==before_direction if is_zero_approx(direction.y) else true),"horizontal or diagonal gesture cancels selection without horizontal scrolling: "+str(direction))
  touch.pressed=false;view._input(touch)
 for notice in [Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT,Node.NOTIFICATION_APPLICATION_FOCUS_OUT,Node.NOTIFICATION_APPLICATION_PAUSED]:
  touch.pressed=true;view._input(touch);drag.relative=Vector2(0,-20);view._input(drag)
  var interrupted: int=view.scroll.scroll_vertical;view.notification(notice);view._input(drag)
  check(view.drag_finger== -1 and not view.dragging_rewards and is_zero_approx(view.drag_fraction) and view.scroll.scroll_vertical==interrupted,"reward interruption cancels old gesture: "+str(notice))
 touch.pressed=true;view._input(touch);touch.pressed=false;touch.canceled=true;view._input(touch);touch.canceled=false
 check(view.drag_finger== -1 and not view.dragging_rewards,"cancelled touch clears reward gesture")
 touch.pressed=true;view._input(touch);view.hide();view.sync()
 check(view.drag_finger== -1 and not view.dragging_rewards and view.scroll.scroll_vertical==0,"closing and reopening rewards clears gesture and returns to top")
 check(rewards.pending==gesture_pending and rewards.rng.state==gesture_rng and rewards.history.is_empty(),"all reward scrolling leaves choices, RNG and grants unchanged")
 view.scroll.scroll_vertical=120;reading_scroll=view.scroll.scroll_vertical
 var initial_calls: int=view.description_calls
 var before_rng: int=rewards.rng.state
 var before_offers: Array=rewards.offers.duplicate(true)
 var initial_texts: Array=view.choices.map(func(b):return b.text)
 for repeat_index in range(25):rewards.changed.emit()
 check(initial_calls==3 and view.description_calls==initial_calls and view.choices.map(func(b):return b.text)==initial_texts,"25 unchanged reward signals reuse three card descriptions without rewriting content")
 check(view.scroll.scroll_vertical==reading_scroll,"unchanged model notifications preserve the reward reading position")
 check(rewards.rng.state==before_rng and rewards.offers==before_offers,"presentation refresh does not consume RNG or change offers")
 # Mutate the existing offer dictionary: cached references must not hide a change.
 var skill_index: int=rewards.offers.find_custom(func(item):return item.kind=="skill")
 var original_level: int=rewards.offers[skill_index].level
 rewards.offers[skill_index].level=original_level%3+1;rewards.changed.emit()
 check(view.description_calls==initial_calls+1 and view.choices[skill_index].text==view.description(rewards.offers[skill_index]),"in-place skill level change refreshes only its own card")
 rewards.offers[skill_index].level=original_level;rewards.changed.emit()
 check(view.choices.map(func(b):return b.text)==initial_texts,"restoring an offer restores its exact description")
 var before_copy: int=view.description_calls
 rewards.offers=rewards.offers.duplicate(true);rewards.changed.emit()
 check(view.description_calls==before_copy,"equal copied offers reuse cached text rather than dictionary identity")
 var first: Dictionary=rewards.offers[0];rewards.offers[0]=rewards.offers[1];rewards.offers[1]=first;rewards.changed.emit()
 check(view.description_calls==before_copy+2 and view.choices[0].text==initial_texts[1] and view.choices[1].text==initial_texts[0],"reordered reward cards refresh their displayed positions")
 rewards.offers=before_offers.duplicate(true);rewards.changed.emit()
 view.scroll.scroll_vertical=120
 var pending: int=rewards.pending
 touch.pressed=true;touch.position=view.choices[0].get_global_rect().get_center();view._input(touch)
 view.choices[0].pressed.emit()
 check(rewards.pending==pending-1,"normal button signal before touch release claims exactly one reward")
 touch.pressed=false;view._input(touch)
 check(view.scroll.scroll_vertical==0,"claiming one reward resets the next offer to the top")
 var history: Array=rewards.history.duplicate(true);var state: int=rewards.rng.state
 check(view.input_locked and view.choices.all(func(b):return b.disabled) and view.refresh.disabled,"new offer is visible with controls briefly disabled")
 check(not view.activate(1) and not view.activate(-1) and rewards.history==history and rewards.rng.state==state,"rapid choice and refresh cannot consume another offer or RNG")
 view.scroll.scroll_vertical=80
 var locked_scroll: int=view.scroll.scroll_vertical
 await create_timer(0.30,true,false,true).timeout
 check(view.scroll.scroll_vertical==locked_scroll and locked_scroll>0,"input guard unlock preserves a position read during the lock")
 check(not view.input_locked and view.choices.all(func(b):return not b.disabled),"controls recover after the real-time input guard")
 check(view.activate(-1),"a deliberate later refresh remains available")
 check(view.scroll.scroll_vertical==0,"a deliberate refresh starts the changed offer at the top")
 var budget: int=rewards.refreshes;var granted: int=rewards.granted_count;var offers: Array=rewards.offers.duplicate(true)
 check(not view.activate(0) and not view.activate(-1) and rewards.refreshes==budget and rewards.granted_count==granted and rewards.offers==offers,"refresh then immediate choice leaves new offer and remaining charges unchanged")
 await create_timer(0.30,true,false,true).timeout
 rewards.refreshes=0;rewards.changed.emit()
 view.scroll.scroll_vertical=80
 var rejected_scroll: int=view.scroll.scroll_vertical
 check(not view.activate(-1) and not view.input_locked,"rejected refresh does not leave controls stuck")
 check(rejected_scroll>0 and view.scroll.scroll_vertical==rejected_scroll,"rejected empty-budget refresh preserves the reading position")
 check(not view.activate(99) and not view.input_locked,"invalid card index is rejected without locking input")
 while rewards.pending>1:rewards.choose(0)
 check(view.activate(0),"reward remains selectable after rejected input")
 await create_timer(0.30,true,false,true).timeout
 check(not view.input_locked and not view.visible,"guard releases even if the last choice hides the panel")
 view.queue_free();rewards.queue_free();await process_frame
 print("REWARDINPUT_RESULT "+JSON.stringify({"checks":checks,"failures":failures}));quit(1 if failures.size() else 0)

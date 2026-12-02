extends SceneTree
const Store=preload("res://experiments/chain_lab/checkpoint_store.gd")
class RefuseClear extends Store:
 func clear() -> bool:return false

class RefuseRead extends Store:
 var blocked:=true
 func load_checkpoint() -> Dictionary:
  if blocked:return {"ok":false,"reason":"storage_unavailable","exists":false}
  return super.load_checkpoint()

var checks: Array=[]
var failures: Array=[]
var storage:=Store.new()
func _initialize() -> void:call_deferred("run")
func check(ok: bool,message: String) -> void:
 if ok:checks.append(message)
 else:failures.append(message)
func frames(count: int=2) -> void:
 for i in count:await process_frame
func same_offers(a: Array,b: Array) -> bool:
 if a.size()!=b.size():return false
 for i in a.size():
  if a[i].kind!=b[i].kind or a[i].key!=b[i].key or int(a[i].level)!=int(b[i].level):return false
 return true
func fixture(persistent: bool) -> Node:
 var game=load("res://experiments/chain_lab/main.tscn").instantiate();game.persist_book=false;game.persist_run=persistent;root.add_child(game);current_scene=game;return game
func run() -> void:
 storage.clear()
 var build_before: String=FileAccess.get_file_as_string("user://sg_m2_build.json") if FileAccess.file_exists("user://sg_m2_build.json") else ""
 var game:=fixture(true);game.rng.seed=12032;game.chain.rng.seed=32012;game.rewards.rng.seed=43032;game.resolver.rng.seed=54032
 game.cycle_speed();game.cycle_speed();game.cycle_speed()
 var ticks:=0
 while game.rewards.pending==0 and not game.over and ticks<3000:
  await physics_frame;ticks+=1
 game.set_process(false);game.set_physics_process(false);await frames()
 var saved:=storage.load_checkpoint()
 check(game.wave==3 and game.rewards.pending==1 and saved.ok,"actual third-wave clear automatically saves an unclaimed award")
 if not saved.ok:
  failures.append("saved record unavailable: "+str(saved));print("CHECKPOINT_RESULT "+JSON.stringify({"checks":checks,"failures":failures}));quit(1);return
 check(saved.data.rewards.completed.size()==3 and saved.data.chain.items.size()==1 and saved.data.rewards.history.is_empty(),"saved clear flags, inventory and reward history agree before selection")
 game.rewards.refresh_offer();await frames();saved=storage.load_checkpoint()
 check(saved.ok and saved.data.rewards.refreshes==0 and same_offers(saved.data.rewards.offers,game.rewards.offers),"spent refresh budget and exact newly rolled offers persist")
 var guard=game.guardians.summon_at(Vector2(560,320),3,1.7,"skeleton")
 guard.remaining=3.25;guard.age=4.75;guard.cooldown=0.33;guard.strikes=7
 game.write_checkpoint();saved=storage.load_checkpoint()
 var snapshot: Dictionary=saved.data.duplicate(true)
 var clone:=fixture(false);clone.set_process(false);clone.set_physics_process(false)
 check(storage.apply(clone,snapshot),"validated checkpoint applies to a fresh game")
 check(clone.guardians.guards.size()==1 and is_equal_approx(clone.guardians.guards[0].power,guard.power) and clone.guardians.guards[0].remaining==3.25 and clone.guardians.guards[0].age==4.75 and is_equal_approx(clone.guardians.guards[0].cooldown,0.33) and clone.guardians.guards[0].strikes==7 and clone.guardians.counts==game.guardians.counts,"guardian life, cooldown, damage and counts restore without re-summoning boost")
 check(clone.rewards.offers==game.rewards.offers and clone.rewards.refreshes==0 and not clone.rewards.refresh_offer(),"restored award cannot gain an extra free refresh")
 for pair in [[game.rng,clone.rng],[game.chain.rng,clone.chain.rng],[game.rewards.rng,clone.rewards.rng],[game.resolver.rng,clone.resolver.rng]]:
  check(pair[0].randf()==pair[1].randf(),"64-bit string seed/state restores the exact next RNG draw")
 check(not storage.apply(clone,snapshot),"checkpoint cannot overwrite an already resumed live game")
 current_scene=game;clone.queue_free();await frames();game.write_checkpoint();saved=storage.load_checkpoint()
 call_deferred("reload_current_scene");await frames(3)
 game=current_scene;game.set_process(false);game.set_physics_process(false)
 check(game.resume_pending and game.checkpoint_view.visible and game.combat_seconds==0,"fresh scene pauses behind explicit continue/new-run prompt")
 var before_clear_prompt:=FileAccess.get_file_as_string(Store.PATH)
 game.buttons.CheckpointNew.pressed.emit();game.buttons.CheckpointNew.pressed.emit()
 check(game.resume_pending and game.checkpoint_view.fresh_armed and FileAccess.get_file_as_string(Store.PATH)==before_clear_prompt,"first clear tap and rapid second tap preserve checkpoint and pending resume")
 game.over=true
 game.buttons.CheckpointResume.pressed.emit()
 check(game.resume_pending and game.checkpoint_view.visible and game.wave==0 and not game.restoring_checkpoint,"actual apply precondition rejects resume without leaving restoring state")
 check(game.checkpoint_view.error_message.text.contains("無法讀回") and not game.checkpoint_view.fresh_armed and not game.checkpoint_view.resume.disabled,"apply refusal is visible and preserves retry while cancelling armed deletion")
 check(FileAccess.get_file_as_string(Store.PATH)==before_clear_prompt and game.persist_run,"apply refusal does not delete or overwrite saved progress")
 game.over=false
 check(storage.clear(),"external deletion removes both native checkpoint generations")
 game.buttons.CheckpointResume.pressed.emit()
 check(game.resume_pending and game.checkpoint_view.heading.text=="進度已不存在" and not game.checkpoint_view.resume.disabled,"missing checkpoint stays in prompt with an explicit retry action")
 game.buttons.CheckpointResume.pressed.emit()
 check(game.resume_pending and game.combat_seconds==0 and not FileAccess.file_exists(Store.PATH),"retrying absent progress neither starts a run nor writes a replacement")
 check(storage.save_data(saved.data),"external valid checkpoint can return after deletion")
 game.offer_checkpoint()
 check(game.resume_pending and game.checkpoint_view.heading.text=="找到波間進度" and game.checkpoint_view.resume.text=="繼續波間進度","restored storage returns to the normal valid preview")
 var updated: Dictionary=saved.data.duplicate(true);updated.game.rest=2.25
 check(storage.save_data(updated),"external update stores another validated intermission")
 var updated_bytes:=FileAccess.get_file_as_string(Store.PATH)
 game.buttons.CheckpointResume.pressed.emit()
 check(game.resume_pending and game.combat_seconds==0 and game.checkpoint_record.data.game.rest==2.25,"changed digest refreshes the preview without applying the checkpoint")
 check(game.checkpoint_view.error_message.text.contains("已更新") and not game.checkpoint_view.fresh_armed and not game.checkpoint_view.resume.disabled,"changed checkpoint visibly requests confirmation and cancels armed deletion")
 check(FileAccess.get_file_as_string(Store.PATH)==updated_bytes,"preview refresh never overwrites changed storage")
 check(storage.save_data(saved.data),"restore original valid checkpoint for another change before confirmation")
 game.buttons.CheckpointResume.pressed.emit()
 check(game.resume_pending and game.checkpoint_record.digest==storage.load_checkpoint().digest,"each further storage change requires another preview review")
 before_clear_prompt=FileAccess.get_file_as_string(Store.PATH)
 var original_read_store=game.checkpoint_store;var read_store:=RefuseRead.new();game.checkpoint_store=read_store
 game.buttons.CheckpointResume.pressed.emit()
 check(game.resume_pending and game.checkpoint_view.visible and not game.checkpoint_view.resume.disabled,"temporary read denial leaves a retry action in the visible prompt")
 check(game.checkpoint_view.resume.text=="重試讀取進度" and game.checkpoint_view.heading.text=="暫時無法讀取進度" and not game.checkpoint_view.fresh_armed,"read denial differs from corruption and cancels pending clear confirmation")
 game.buttons.CheckpointResume.pressed.emit()
 check(game.resume_pending and not game.checkpoint_view.resume.disabled and FileAccess.get_file_as_string(Store.PATH)==before_clear_prompt,"repeated read denial keeps retry enabled and preserves saved bytes")
 read_store.blocked=false
 game.buttons.CheckpointResume.pressed.emit();await frames()
 check(not game.resume_pending and game.wave==3,"retry after read access returns restores the actual saved wave")
 game.checkpoint_store=original_read_store
 check(not game.checkpoint_view.fresh_armed,"continuing cancels the armed clear operation")
 var before_focus_checks:=FileAccess.get_file_as_string(Store.PATH)
 var focus_prompt=load("res://experiments/chain_lab/checkpoint_view.gd").new();root.add_child(focus_prompt);focus_prompt.show_record({"ok":false})
 var clear_requests: Array=[];focus_prompt.new_run_requested.connect(func():clear_requests.append(true))
 for notification in [Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT,Node.NOTIFICATION_APPLICATION_FOCUS_OUT,Node.NOTIFICATION_APPLICATION_PAUSED]:
  focus_prompt.request_new_run();focus_prompt.confirm_after=Time.get_ticks_msec()-1
  focus_prompt.notification(notification)
  check(not focus_prompt.fresh_armed and focus_prompt.confirm_after==0 and focus_prompt.fresh.text=="重新開局・清除波間進度","focus interruption cancels an already mature clear confirmation: "+str(notification))
  focus_prompt.request_new_run()
  check(focus_prompt.fresh_armed and clear_requests.is_empty(),"first post-interruption tap only arms confirmation: "+str(notification))
  focus_prompt.reset_confirmation()
 focus_prompt.request_new_run();focus_prompt.confirm_after=Time.get_ticks_msec()-1;focus_prompt.request_new_run()
 check(clear_requests.size()==1 and not focus_prompt.fresh_armed,"deliberate two-step clear still emits once after interrupted attempts")
 check(FileAccess.get_file_as_string(Store.PATH)==before_focus_checks,"isolated focus-confirmation checks preserve real checkpoint bytes")
 focus_prompt.request_new_run();focus_prompt.confirm_until=Time.get_ticks_msec()-1;focus_prompt._process(0)
 check(not focus_prompt.fresh_armed and not focus_prompt.is_processing() and focus_prompt.confirm_until==0 and focus_prompt.fresh.text=="重新開局・清除波間進度","expired confirmation resets its real label and disables idle processing")
 check(clear_requests.size()==1 and FileAccess.get_file_as_string(Store.PATH)==before_focus_checks,"expiry alone never emits deletion or changes checkpoint bytes")
 focus_prompt.request_new_run();focus_prompt.confirm_after=Time.get_ticks_msec()-1;focus_prompt.confirm_until=Time.get_ticks_msec()-1
 focus_prompt.request_new_run()
 check(focus_prompt.fresh_armed and focus_prompt.confirm_after>Time.get_ticks_msec() and focus_prompt.confirm_until>Time.get_ticks_msec() and clear_requests.size()==1,"late tap rearms instead of deleting even before a process tick")
 focus_prompt.request_new_run()
 check(clear_requests.size()==1 and focus_prompt.fresh_armed,"rapid second tap after expiry still respects the original guard")
 focus_prompt.confirm_after=Time.get_ticks_msec()-1;focus_prompt.request_new_run()
 check(clear_requests.size()==2 and not focus_prompt.fresh_armed and not focus_prompt.is_processing(),"deliberate confirmation within the new window still clears once")
 focus_prompt.request_new_run()
 check(not focus_prompt.cancel_clear.disabled,"armed confirmation exposes explicit cancel action")
 focus_prompt.cancel_clear.pressed.emit()
 check(not focus_prompt.fresh_armed and focus_prompt.cancel_clear.disabled and not focus_prompt.is_processing(),"cancel button resets confirmation and disables itself")
 check(clear_requests.size()==2 and FileAccess.get_file_as_string(Store.PATH)==before_focus_checks,"explicit cancel preserves save bytes and emits no clear request")
 focus_prompt.request_new_run()
 check(focus_prompt.fresh_armed and clear_requests.size()==2,"first clear tap after cancel only rearms")
 focus_prompt.reset_confirmation()
 focus_prompt.request_new_run();focus_prompt.confirm_after=Time.get_ticks_msec()-1
 focus_prompt.size+=Vector2(0,8);await frames()
 check(not focus_prompt.fresh_armed and focus_prompt.cancel_clear.disabled and not focus_prompt.is_processing(),"actual panel resize cancels mature clear confirmation")
 focus_prompt.request_new_run()
 check(focus_prompt.fresh_armed and clear_requests.size()==2,"first clear action after resizing only rearms")
 check(FileAccess.get_file_as_string(Store.PATH)==before_focus_checks,"resize and rearming preserve saved checkpoint bytes")
 focus_prompt.queue_free()
 var small:=SubViewport.new();small.size=Vector2i(1280,720);root.add_child(small)
 var compact=load("res://experiments/chain_lab/checkpoint_view.gd").new();compact.theme=load("res://localization/zh_hant_theme.tres");small.add_child(compact)
 compact.show_record({"ok":true,"source":"backup","data":saved.data});compact.show_resume_error();await frames(5)
 check(compact.cancel_clear.get_global_rect().end.y<=720 and compact.resume.get_global_rect().position.y>=0,"backup description plus error keeps all actions inside a 720-high themed viewport")
 check(compact.scroll.get_v_scroll_bar().max_value>compact.scroll.get_v_scroll_bar().page,"long checkpoint description overflows only inside its scroll region")
 compact.scroll.scroll_vertical=100;await frames()
 check(compact.scroll.scroll_vertical>0 and compact.cancel_clear.get_global_rect().end.y<=720,"scrolling checkpoint text leaves action controls fixed and reachable")
 compact.show_record({"ok":true,"data":saved.data});await frames()
 check(compact.scroll.scroll_vertical==0,"new checkpoint preview starts its description at the top")
 small.queue_free()


 check(not game.resume_pending and game.wave==3 and game.rewards.pending==1 and game.rewards.refreshes==0,"real continue button restores saved intermission and award queue")
 var pick:=0
 for i in game.rewards.offers.size():
  if game.rewards.offers[i].kind=="gem":pick=i
 game.rewards.choose(pick);await frames();saved=storage.load_checkpoint()
 check(saved.ok and game.chain.items.size()==2 and saved.data.chain.items.size()==2 and saved.data.rewards.granted_count==1 and saved.data.game.edit_open,"last award saves inventory and pending equipment confirmation together")
 game.chain.equip(1,1);game.chain.connect_slots(0,1);game.queue_checkpoint();await frames();saved=storage.load_checkpoint()
 check(saved.data.chain.slots[1]==1 and saved.data.chain.edges==[{"from":0.0,"to":1.0}],"physical equipment and graph edges persist after actual edits")
 call_deferred("reload_current_scene");await frames(3);game=current_scene;game.set_process(false);game.set_physics_process(false);game.buttons.CheckpointResume.pressed.emit();await frames()
 check(game.chain.items.size()==2 and game.rewards.pending==0 and game.rewards.granted_count==1 and not game.rewards.choose(0),"second scene reload cannot grant the same award again")
 check(game.chain.slots[1]==1 and game.chain.edges.size()==1 and game.edit_open,"restored equipment confirmation uses the saved owned graph")
 var valid: Dictionary=storage.capture(game);check(storage.validate(valid),"restored game can make a validated next-generation checkpoint")
 for mutation in ["duplicate_item","edge_bounds","unknown_skill","health","bad_rng","missing_clear","awards","nonfinite"]:
  var bad: Dictionary=valid.duplicate(true)
  match mutation:
   "duplicate_item":bad.chain.slots[1]=0
   "edge_bounds":bad.chain.edges=[{"from":99,"to":1}]
   "unknown_skill":bad.chain.items[0].key="unknown"
   "health":bad.tower.hp=-1
   "bad_rng":bad.rng.rewards.state="184467440737095516160"
   "missing_clear":bad.rewards.completed=[]
   "awards":bad.rewards.granted_count+=1
   "nonfinite":bad.game.combat_seconds=INF
  check(not storage.validate(bad),"reject malformed checkpoint: "+mutation)
 var raw:=FileAccess.get_file_as_string(Store.PATH);game.remaining=3
 check(not storage.save_game(game) and FileAccess.get_file_as_string(Store.PATH)==raw,"unsafe active-wave save preserves last valid checkpoint")
 game.remaining=0;game.chain.kit_loaded=true
 check(not storage.save_game(game) and FileAccess.get_file_as_string(Store.PATH)==raw,"training inventory cannot overwrite normal checkpoint")
 game.chain.kit_loaded=false
 var file:=FileAccess.open(Store.PATH,FileAccess.WRITE);file.store_string("{truncated");file.close()
 var backup:=storage.load_checkpoint();check(backup.ok and backup.source=="backup","corrupt primary falls back to previously validated backup")
 storage.clear();file=FileAccess.open(Store.PATH,FileAccess.WRITE);file.store_string(JSON.stringify({"format":Store.FORMAT,"schema":99,"payload":"{}","sha256":"{}".sha256_text()}));file.close()
 var unsupported:=storage.load_checkpoint();check(not unsupported.ok and unsupported.exists and FileAccess.file_exists(Store.PATH),"unsupported schema is rejected and retained until explicit new-run choice")
 game.persist_run=true;game.resume_pending=true;game.checkpoint_view.show_record(unsupported)
 game.buttons.CheckpointNew.pressed.emit()
 check(FileAccess.file_exists(Store.PATH) and game.checkpoint_view.fresh_armed,"corrupt or unsupported progress is retained after first clear tap")
 game.checkpoint_view.hide();game.buttons.CheckpointNew.pressed.emit()
 check(not game.checkpoint_view.fresh_armed and FileAccess.file_exists(Store.PATH),"hidden checkpoint prompt rejects stale clear input and resets confirmation")
 var original_store=game.checkpoint_store;game.checkpoint_store=RefuseClear.new()
 var before_failed_clear:=FileAccess.get_file_as_string(Store.PATH)
 game.checkpoint_view.show_record(unsupported);game.buttons.CheckpointNew.pressed.emit();game.checkpoint_view.confirm_after=Time.get_ticks_msec()-1;game.buttons.CheckpointNew.pressed.emit()
 check(game.resume_pending and game.persist_run and game.checkpoint_view.visible and current_scene==game,"failed deletion keeps the current resume prompt and persistence enabled")
 check(game.checkpoint_view.error_message.text.contains("無法清除") and not game.checkpoint_view.fresh_armed,"failed deletion shows inline error and resets confirmation")
 check(FileAccess.get_file_as_string(Store.PATH)==before_failed_clear,"refused deletion preserves checkpoint bytes")
 game.buttons.CheckpointNew.pressed.emit()
 check(game.checkpoint_view.fresh_armed and current_scene==game,"retry after deletion failure requires another deliberate confirmation")
 game.checkpoint_store=original_store
 game.checkpoint_view.show_record(unsupported);game.buttons.CheckpointNew.pressed.emit()
 game.checkpoint_view.confirm_after=Time.get_ticks_msec()-1
 game.buttons.CheckpointNew.pressed.emit();await frames(3);game=current_scene;game.set_process(false);game.set_physics_process(false)
 check(not game.resume_pending and game.chain.items.size()==1 and not FileAccess.file_exists(Store.PATH) and not FileAccess.file_exists(Store.PATH+".bak"),"explicit new-run button clears checkpoint and backup before fresh start")
 check((FileAccess.get_file_as_string("user://sg_m2_build.json") if FileAccess.file_exists("user://sg_m2_build.json") else "")==build_before,"legacy build save is not interpreted or overwritten as a run checkpoint")
 game.queue_free();await frames();storage.clear()
 print("CHECKPOINT_RESULT "+JSON.stringify({"checks":checks,"failures":failures}));quit(0 if failures.is_empty() else 1)

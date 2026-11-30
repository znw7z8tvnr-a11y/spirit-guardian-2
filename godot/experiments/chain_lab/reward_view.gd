extends PanelContainer
const Zh=preload("res://localization/zh_hant.gd")
var model: Node
var summary: Label
var choices: Array=[]
# One immutable value signature per visible card; never retain mutable offers.
var card_signatures: Array=[]
var scroll: ScrollContainer
var shown_round: Array=[]
var refresh: Button
var drag_finger:=-1
var drag_origin:=Vector2.ZERO
var dragging_rewards:=false
var drag_fraction:=0.0
var input_locked:=false
const INPUT_GUARD_SECONDS=0.25
func _ready() -> void:
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);offset_left=16;offset_right=-16;offset_top=16;offset_bottom=-16
 var style:=StyleBoxFlat.new();style.bg_color=Color("182137");style.set_content_margin_all(24);add_theme_stylebox_override("panel",style)
 scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(scroll)
 var box:=VBoxContainer.new();box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(box)
 var title:=Label.new();title.text="靈境贈禮｜選擇一項本局獎勵";box.add_child(title)
 summary=Label.new();summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;box.add_child(summary)
 refresh=Button.new();refresh.custom_minimum_size.y=72;box.add_child(refresh);refresh.pressed.connect(func():activate(-1))
 for i in range(3):
  var button:=Button.new();button.custom_minimum_size=Vector2(800,118);button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;box.add_child(button);choices.append(button)
  card_signatures.append([])
  button.pressed.connect(func():activate(i))
 var help:=Label.new();help.text="物品進入圖示背包，由你決定裝在哪一格；詞條立即生效。選擇期間戰鬥暫停。";help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;box.add_child(help)
 visibility_changed.connect(func():
  if not is_visible_in_tree():reset_drag(true)
 )
 hide()
func bind(rewards: Node) -> void:
 model=rewards;model.changed.connect(sync);sync()
func description(item: Dictionary) -> String:
 if item.kind=="skill":return "%s・%d 級\n攻擊技能｜%s" % [Zh.spell(str(item.key)),int(item.level),preload("res://experiments/chain_lab/spell_effects.gd").description(str(item.key))]
 if item.kind=="gem":return "%s・%d 級\n%s" % [preload("res://experiments/chain_lab/gem_rules.gd").title(str(item.key)),int(item.level),preload("res://experiments/chain_lab/gem_rules.gd").description(str(item.key),int(item.level))]
 return "再啟靈思｜本局之後每次獎勵多一次刷新" if item.key=="refresh" else "靈能增幅｜本局法術攻擊加成增加 10%"
func sync() -> void:
 # Guard/unlock syncs are not new offers; preserve the reading position.
 var round: Array=[model.granted_count,model.pending,model.refreshes]
 var new_offer: bool=not visible or shown_round!=round
 visible=model.pending>0
 if not visible:return
 summary.text="尚有 %d 次選擇｜刷新詞條 %d 層｜法術詞條加成 +%d%%\n每次固定包含技能、寶石與詞條各一項；刷新不消耗已取得物品；整組至少一項內容不同，換順序不算，不保證升級。" % [model.pending,model.extra_refresh,model.attack_stacks*10]
 refresh.text="刷新選項（剩餘 %d 次）" % model.refreshes;refresh.disabled=input_locked or model.refreshes<=0
 for i in choices.size():
  choices[i].disabled=input_locked
  var item: Dictionary=model.offers[i]
  var signature: Array=[str(item.kind),str(item.key),int(item.level)]
  if card_signatures[i]!=signature:
   new_offer=true
   var text:=description(item)
   if choices[i].text!=text:choices[i].text=text
   card_signatures[i]=signature
 shown_round=round
 if new_offer:
  reset_drag(true);scroll.scroll_vertical=0

func activate(index: int) -> bool:
 if not is_visible_in_tree() or input_locked or dragging_rewards or not is_instance_valid(model):return false
 if index< -1 or index>=model.offers.size():return false
 input_locked=true
 var accepted: bool=model.refresh_offer() if index== -1 else model.choose(index)
 if not accepted:
  input_locked=false;sync();return false
 sync()
 get_tree().create_timer(INPUT_GUARD_SECONDS,true,false,true).timeout.connect(unlock_input)
 return true
func unlock_input() -> void:
 input_locked=false
 if is_instance_valid(model):sync()

func reset_drag(cancel_press: bool=false) -> void:
 drag_finger=-1;dragging_rewards=false;drag_fraction=0.0
 if cancel_press:
  for button in choices+[refresh]:
   if is_instance_valid(button):button.notification(Control.NOTIFICATION_SCROLL_BEGIN)
func _input(event: InputEvent) -> void:
 if not is_visible_in_tree() or not is_instance_valid(scroll):return
 if event is InputEventScreenTouch:
  if event.canceled:
   if event.index==drag_finger:reset_drag(true);get_viewport().set_input_as_handled()
   return
  if event.pressed:
   if drag_finger<0 and scroll.get_global_rect().has_point(event.position):
    drag_finger=event.index;drag_origin=event.position;dragging_rewards=false;drag_fraction=0.0
  elif event.index==drag_finger:
   if dragging_rewards:get_viewport().set_input_as_handled()
   reset_drag()
 elif event is InputEventScreenDrag and event.index==drag_finger:
  if dragging_rewards or event.position.distance_squared_to(drag_origin)>12.0*12.0:
   if not dragging_rewards:
    dragging_rewards=true
    for button in choices+[refresh]:button.notification(Control.NOTIFICATION_SCROLL_BEGIN)
   drag_fraction-=event.relative.y
   var step:=int(drag_fraction);drag_fraction-=step
   var before: int=scroll.scroll_vertical
   scroll.scroll_vertical+=step
   if scroll.scroll_vertical-before!=step:drag_fraction=0.0
   get_viewport().set_input_as_handled()
func _notification(what: int) -> void:
 if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:reset_drag(true)

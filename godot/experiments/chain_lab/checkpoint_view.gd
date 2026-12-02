extends PanelContainer
signal resume_requested
signal new_run_requested
var heading: Label
var detail: Label
var scroll: ScrollContainer
var error_message: Label
var resume: Button
var fresh: Button
var cancel_clear: Button
var fresh_armed:=false
var confirm_after:=0
var confirm_until:=0
const CONFIRM_DELAY_MS=350
const CONFIRM_WINDOW_MS=5000
func _ready() -> void:
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);offset_left=24;offset_right=-24;offset_top=24;offset_bottom=-24
 var bg:=StyleBoxFlat.new();bg.bg_color=Color("101a2c");bg.set_content_margin_all(24);add_theme_stylebox_override("panel",bg)
 var box:=VBoxContainer.new();box.add_theme_constant_override("separation",18);add_child(box)
 heading=Label.new();heading.add_theme_font_size_override("font_size",34);box.add_child(heading)
 scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;box.add_child(scroll)
 detail=Label.new();detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(detail)
 error_message=Label.new();error_message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;error_message.add_theme_color_override("font_color",Color("ffb5a6"));box.add_child(error_message)
 resume=Button.new();resume.text="繼續波間進度";resume.custom_minimum_size.y=72;box.add_child(resume);resume.pressed.connect(request_resume)
 fresh=Button.new();fresh.text="重新開局・清除波間進度";fresh.custom_minimum_size.y=72;box.add_child(fresh);fresh.pressed.connect(request_new_run)
 cancel_clear=Button.new();cancel_clear.text="取消清除";cancel_clear.custom_minimum_size.y=72;box.add_child(cancel_clear);cancel_clear.disabled=true;cancel_clear.pressed.connect(reset_confirmation)
 visibility_changed.connect(func():
  if not visible:reset_confirmation()
 )
 scroll.scroll_started.connect(cancel_interrupted_input)
 resized.connect(cancel_interrupted_input)
 hide();set_process(false)
func show_record(record: Dictionary) -> void:
 reset_confirmation();error_message.text="";scroll.scroll_vertical=0
 var unavailable: bool=record.get("reason","")=="storage_unavailable"
 var missing: bool=not record.ok and record.get("reason","")=="missing" and record.has("exists") and not record.exists
 resume.disabled=not record.ok and not unavailable and not missing
 resume.text="重試讀取進度" if unavailable or missing else "繼續波間進度"
 if record.ok:
  var data: Dictionary=record.data;var wave:=int(data.game.wave)
  heading.text="找到備份波間進度" if record.get("source","")=="backup" else "找到波間進度"
  var phase: String="領完末波獎勵後結算" if wave==20 else "下一波：%d／20" % (wave+1)
  detail.text="已完成第 %d 波｜%s\n尚有 %d 次獎勵選擇｜持有物品 %d 件\n核心 %d／%d｜城牆 %d／%d\n本局成長、配置、冷卻與獎勵會一起讀回。\n\n戰鬥中中斷會回到最近波間，不會原地恢復半途戰鬥。\n這份進度只在此瀏覽器／裝置保存。" % [wave,phase,int(data.rewards.pending),data.chain.items.size(),data.tower.hp,data.tower.max_hp,data.tower.wall_hp,data.tower.wall_max]
  if record.get("source","")=="backup":detail.text+="\n\n原進度無法讀取；繼續時使用較早備份。"
 elif missing:
  heading.text="進度已不存在"
  detail.text="目前找不到波間進度或備份，可能已在其他分頁清除。\n可重試讀取進度，或確認後重新開局。"
 elif unavailable:
  heading.text="暫時無法讀取進度"
  detail.text="瀏覽器暫時禁止讀取本機進度，尚未判定資料損壞。\n請選擇重試讀取進度；不必先清除存檔。"
 else:
  heading.text="波間進度無法讀取"
  detail.text="進度格式不支援、資料損壞或驗證未通過。原檔會先保留，選擇重新開局才會清除。共振紀錄書不受影響。"
 show()

func show_updated_record(record: Dictionary) -> void:
 show_record(record)
 error_message.text="存檔內容已更新。請確認上方進度，再按一次繼續。"

func show_resume_error() -> void:
 reset_confirmation()
 error_message.text="目前無法讀回續玩進度。存檔尚未清除，請重試或重新開啟頁面。"

func show_clear_error() -> void:
 reset_confirmation()
 error_message.text="無法清除續玩進度。請重試，或選擇繼續波間進度。"

func reset_confirmation() -> void:
 fresh_armed=false;confirm_after=0;confirm_until=0;set_process(false)
 cancel_clear.disabled=true
 fresh.text="重新開局・清除波間進度"
func request_resume() -> void:
 if not is_visible_in_tree() or resume.disabled:return
 reset_confirmation();resume_requested.emit()
func request_new_run() -> void:
 if not is_visible_in_tree():return
 var now:=Time.get_ticks_msec()
 if fresh_armed and now>=confirm_until:reset_confirmation()
 if not fresh_armed:
  fresh_armed=true;confirm_after=now+CONFIRM_DELAY_MS;confirm_until=now+CONFIRM_WINDOW_MS;set_process(true)
  cancel_clear.disabled=false
  fresh.text="確認清除波間進度・重新開局（%d 秒內）" % int(CONFIRM_WINDOW_MS/1000)
  return
 if now<confirm_after:return
 reset_confirmation();new_run_requested.emit()

func _process(_delta: float) -> void:
 if fresh_armed and Time.get_ticks_msec()>=confirm_until:reset_confirmation()

func _notification(what: int) -> void:
 if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
  cancel_interrupted_input()

func cancel_interrupted_input() -> void:
 if not is_instance_valid(fresh):return
 reset_confirmation()
 fresh.notification(Control.NOTIFICATION_SCROLL_BEGIN)
 cancel_clear.notification(Control.NOTIFICATION_SCROLL_BEGIN)
 if is_instance_valid(resume):resume.notification(Control.NOTIFICATION_SCROLL_BEGIN)

func scroll_state() -> Dictionary:
 var rect:=scroll.get_global_rect();var bar:=scroll.get_v_scroll_bar()
 return {"position":scroll.scroll_vertical,"overflow":maxf(0,bar.max_value-bar.page),"rect":[rect.get_center().x,rect.get_center().y,rect.size.x,rect.size.y]}

"""Actual touch + same-origin page reload; no gameplay state injection."""
import argparse,asyncio,functools,http.server,json,os,pathlib,threading
from playwright.async_api import async_playwright
ROOT=pathlib.Path(__file__).resolve().parents[1]; REPORT=ROOT/'docs/checkpoint';REPORT.mkdir(exist_ok=True)
p=argparse.ArgumentParser();p.add_argument('--directory',default=str(ROOT/'godot/export/lab'));p.add_argument('--entry',default='/');p.add_argument('--label',default='web');args=p.parse_args()
server=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(http.server.SimpleHTTPRequestHandler,directory=args.directory));threading.Thread(target=server.serve_forever,daemon=True).start()
async def main():
 results={}
 async with async_playwright() as pw:
  browser=await pw.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH'),headless=True,args=['--no-sandbox','--enable-webgl','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'])
  try:
   for orientation,size in [('landscape',{'width':1180,'height':820}),('portrait',{'width':820,'height':1180})]:
    context=await browser.new_context(viewport=size,has_touch=True,device_scale_factor=1);page=await context.new_page();errors=[];logs=[]
    page.on('pageerror',lambda e:errors.append(str(e)));page.on('console',lambda m:logs.append(m.text))
    await page.goto(f'http://127.0.0.1:{server.server_port}{args.entry}?debug=1&seed=12032')
    async def ready():await page.wait_for_function('window.SG_LAB_STATE!==undefined',timeout=60000)
    async def state():return await page.evaluate('window.SG_LAB_STATE')
    async def tap(key):
     s=await state();rect=await page.locator('#canvas').bounding_box();x,y,w,h=s['buttons'][key];vw,vh=s['viewport'];assert 0<=x-w/2<x+w/2<=vw+1 and 0<=y-h/2<y+h/2<=vh+1,(key,[x,y,w,h],s['viewport'])
     await page.touchscreen.tap(rect['x']+x/vw*rect['width'],rect['y']+y/vh*rect['height']);await page.wait_for_timeout(350)
    async def reload():
     await page.wait_for_timeout(50);await page.reload();await ready();await page.wait_for_timeout(500)
    await ready();await page.wait_for_timeout(1000);assert not (await state())['resume_pending']
    for speed in [2,4,8]:await tap('Speed');assert (await state())['speed']==speed
    await page.wait_for_function('window.SG_LAB_STATE.wave===3&&window.SG_LAB_STATE.reward_pending===1&&window.SG_LAB_STATE.checkpoint_wave===3',timeout=70000)
    await tap('RewardRefresh');saved=await state();assert saved['reward_refreshes']==0 and saved['userfs_persistent']
    await reload();prompt=await state();assert prompt['resume_pending'] and prompt['combat_seconds']==0
    await page.screenshot(path=str(REPORT/f'continue-{args.label}-{orientation}.png'))
    await tap('CheckpointResume');restored=await state()
    assert not restored['resume_pending'] and restored['wave']==3 and restored['reward_pending']==1 and restored['reward_refreshes']==0
    assert restored['reward_offers']==saved['reward_offers'] and restored['kills']==saved['kills'] and restored['growth_levels']==saved['growth_levels'] and restored['wall_hp']==saved['wall_hp']
    pick=next(i for i,v in enumerate(restored['reward_offers']) if v['kind']=='gem');await tap(f'Reward {pick}');owned=await state();assert owned['item_count']==2 and owned['reward_granted']==1 and owned['edit_open']
    await tap('Random');equipped=await state();assert equipped['slots'][1]>=0 and len(equipped['edges'])==1
    stored=await page.evaluate("JSON.parse(localStorage.getItem('sg_chain_lab_run_v1'))")
    stored_data=json.loads(stored['payload']);assert stored_data['rewards']['granted_count']==1 and stored_data['chain']['slots']==equipped['slots'] and stored_data['chain']['edges']==equipped['edges'],stored_data
    await reload();assert (await state())['resume_pending'];await tap('CheckpointResume');second=await state()
    assert second['reward_pending']==0 and second['reward_granted']==1 and second['item_count']==2 and second['edit_open'] and second['slots']==equipped['slots'] and second['edges']==equipped['edges'], {'second':second,'equipped':equipped}
    await page.screenshot(path=str(REPORT/f'equipment-{args.label}-{orientation}.png'))
    backup=await page.evaluate("JSON.parse(localStorage.getItem('sg_chain_lab_run_v1.bak'))")
    backup_data=json.loads(backup['payload'])
    await reload()
    original_primary=await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")
    original_backup=await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1.bak')")
    await page.evaluate("localStorage.removeItem('sg_chain_lab_run_v1');localStorage.removeItem('sg_chain_lab_run_v1.bak')")
    for _ in range(2):
     await tap('CheckpointResume')
     absent=await state()
     assert absent['resume_pending'] and not absent['checkpoint_resume_disabled']
     assert await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')===null&&localStorage.getItem('sg_chain_lab_run_v1.bak')===null")
    await page.screenshot(path=str(REPORT/f'missing-preview-{args.label}-{orientation}.png'))
    await page.evaluate("values=>{localStorage.setItem('sg_chain_lab_run_v1',values[0]);localStorage.setItem('sg_chain_lab_run_v1.bak',values[1]);}",[original_primary,original_backup])
    await tap('CheckpointResume')
    assert not (await state())['resume_pending'] and (await state())['slots']==second['slots']
    await reload()
    assert json.loads(original_primary)['sha256']!=json.loads(original_backup)['sha256']
    await page.evaluate("value=>localStorage.setItem('sg_chain_lab_run_v1',value)",original_backup)
    await tap('CheckpointResume')
    updated_preview=await state()
    assert updated_preview['resume_pending'] and '已更新' in updated_preview['checkpoint_error'] and not updated_preview['checkpoint_resume_disabled']
    assert await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")==original_backup
    await page.set_viewport_size({'width':1280,'height':720});await page.wait_for_timeout(600)
    compact=await state();vw,vh=compact['viewport']
    for key in ['CheckpointResume','CheckpointNew','CheckpointCancel']:
     x,y,w,h=compact['buttons'][key]
     assert y-h/2>=0 and y+h/2<=vh,(key,compact['buttons'][key],compact['viewport'])
    assert compact['checkpoint_scroll']['overflow']>0
    rect=await page.locator('#canvas').bounding_box();x,y,w,h=compact['checkpoint_scroll']['rect']
    tx=rect['x']+x/vw*rect['width'];ty=rect['y']+(y+h*0.35)/vh*rect['height'];distance=h*0.7/vh*rect['height']
    await tap('CheckpointNew')
    cdp=await context.new_cdp_session(page)
    await cdp.send('Input.dispatchTouchEvent',{'type':'touchStart','touchPoints':[{'x':tx,'y':ty,'id':7}]})
    for step in range(1,9):
     await cdp.send('Input.dispatchTouchEvent',{'type':'touchMove','touchPoints':[{'x':tx,'y':ty-distance*step/8,'id':7}]});await page.wait_for_timeout(30)
    await cdp.send('Input.dispatchTouchEvent',{'type':'touchEnd','touchPoints':[]});await cdp.detach();await page.wait_for_timeout(250)
    assert (await state())['checkpoint_scroll']['position']>0 and (await state())['resume_pending']
    assert await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")==original_backup
    await tap('CheckpointNew')
    assert (await state())['resume_pending'] and await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")==original_backup
    await tap('CheckpointCancel')
    await page.screenshot(path=str(REPORT/f'compact-scroll-{args.label}-{orientation}.png'))
    await page.set_viewport_size(size);await page.wait_for_timeout(400)
    await page.screenshot(path=str(REPORT/f'updated-preview-{args.label}-{orientation}.png'))
    await tap('CheckpointResume')
    updated_resume=await state()
    assert not updated_resume['resume_pending'] and updated_resume['wave']==backup_data['game']['wave'] and updated_resume['slots']==backup_data['chain']['slots'] and updated_resume['reward_granted']==backup_data['rewards']['granted_count']
    await page.evaluate("values=>{localStorage.setItem('sg_chain_lab_run_v1',values[0]);localStorage.setItem('sg_chain_lab_run_v1.bak',values[1]);}",[original_primary,original_backup])
    await page.evaluate("localStorage.setItem('sg_chain_lab_run_v1','{truncated')")
    await reload();assert (await state())['resume_pending'];await tap('CheckpointResume');recovered=await state()
    assert recovered['wave']==backup_data['game']['wave'] and recovered['slots']==backup_data['chain']['slots'] and recovered['reward_granted']==backup_data['rewards']['granted_count']
    await reload();protected_save=await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")
    before_clear=await state();rect=await page.locator('#canvas').bounding_box();x,y,w,h=before_clear['buttons']['CheckpointNew'];vw,vh=before_clear['viewport']
    for _ in range(2):await page.touchscreen.tap(rect['x']+x/vw*rect['width'],rect['y']+y/vh*rect['height'])
    await page.wait_for_timeout(400)
    assert (await state())['resume_pending'] and await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")==protected_save
    await page.screenshot(path=str(REPORT/f'confirm-clear-{args.label}-{orientation}.png'))
    assert (await state())['buttons']['CheckpointNew']==before_clear['buttons']['CheckpointNew'], 'clear action must not move when cancel becomes enabled'
    await tap('CheckpointCancel')
    assert (await state())['resume_pending'] and await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")==protected_save
    await tap('CheckpointNew')
    assert (await state())['resume_pending'] and await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")==protected_save
    await page.screenshot(path=str(REPORT/f'cancel-clear-{args.label}-{orientation}.png'))
    # Real-time expiry while the game retains its saved 8x speed.
    await page.wait_for_timeout(5250)
    assert (await state())['resume_pending'] and await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")==protected_save
    await tap('CheckpointNew')
    assert (await state())['resume_pending'] and await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")==protected_save
    await page.screenshot(path=str(REPORT/f'expiry-clear-{args.label}-{orientation}.png'))
    await page.set_viewport_size({'width':size['height'],'height':size['width']});await page.wait_for_timeout(500)
    await tap('CheckpointNew')
    assert (await state())['resume_pending'] and await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")==protected_save
    await page.screenshot(path=str(REPORT/f'rotation-clear-{args.label}-{orientation}.png'))
    await page.set_viewport_size(size);await page.wait_for_timeout(500)
    await tap('CheckpointNew')
    assert (await state())['resume_pending'] and await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")==protected_save
    await page.evaluate("document.getElementById('canvas').blur();window.dispatchEvent(new Event('blur'))")
    await page.wait_for_timeout(150);await page.locator('#canvas').focus()
    await tap('CheckpointNew')
    assert (await state())['resume_pending'] and await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")==protected_save
    await page.screenshot(path=str(REPORT/f'focus-clear-{args.label}-{orientation}.png'))
    await page.evaluate("(()=>{window.sgOriginalRemove=Storage.prototype.removeItem;Storage.prototype.removeItem=function(k){if(String(k).startsWith('sg_chain_lab_run_v1'))throw new DOMException('blocked','SecurityError');return window.sgOriginalRemove.call(this,k);};})()")
    await tap('CheckpointNew')
    failed_clear=await state()
    assert failed_clear['resume_pending'] and '無法清除' in failed_clear['checkpoint_error']
    assert await page.evaluate("localStorage.getItem('sg_chain_lab_run_v1')")==protected_save
    await page.screenshot(path=str(REPORT/f'clear-error-{args.label}-{orientation}.png'))
    await page.evaluate("Storage.prototype.removeItem=window.sgOriginalRemove;delete window.sgOriginalRemove")
    await page.evaluate("(()=>{window.sgOriginalGet=Storage.prototype.getItem;Storage.prototype.getItem=function(k){if(String(k).startsWith('sg_chain_lab_run_v1'))throw new DOMException('blocked','SecurityError');return window.sgOriginalGet.call(this,k);};})()")
    for _ in range(2):
     await tap('CheckpointResume')
     denied=await state()
     assert denied['resume_pending'] and not denied['checkpoint_resume_disabled']
     assert await page.evaluate("window.sgOriginalGet.call(localStorage,'sg_chain_lab_run_v1')")==protected_save
    await page.screenshot(path=str(REPORT/f'read-retry-{args.label}-{orientation}.png'))
    await page.evaluate("Storage.prototype.getItem=window.sgOriginalGet;delete window.sgOriginalGet")
    await tap('CheckpointResume')
    assert not (await state())['resume_pending'] and (await state())['wave']==json.loads(json.loads(protected_save)['payload'])['game']['wave']
    await reload()
    assert (await state())['resume_pending'] and (await state())['checkpoint_error']==''
    await tap('CheckpointNew')
    assert (await state())['resume_pending']
    await tap('CheckpointNew');await page.wait_for_function('window.SG_LAB_STATE.resume_pending===false&&window.SG_LAB_STATE.item_count===1&&window.SG_LAB_STATE.wave<3',timeout=15000)
    fresh=await state();assert fresh['reward_granted']==0 and fresh['speed']==1
    await reload();assert not (await state())['resume_pending']
    await page.evaluate("(()=>{const original=Storage.prototype.setItem;Storage.prototype.setItem=function(k,v){if(k.startsWith('sg_chain_lab_run_v1'))throw new DOMException('quota','QuotaExceededError');return original.call(this,k,v);}})()")
    for speed in [2,4,8]:await tap('Speed');assert (await state())['speed']==speed
    await page.wait_for_function('window.SG_LAB_STATE.wave===3&&window.SG_LAB_STATE.reward_pending===1',timeout=70000)
    quota=await state();assert quota['checkpoint_wave']==0 and '空間不足' in quota['checkpoint_status']
    await page.add_init_script("(()=>{const original=Storage.prototype.getItem;Storage.prototype.getItem=function(k){if(k.startsWith('sg_chain_lab_run_v1'))throw new DOMException('blocked','SecurityError');return original.call(this,k);}})()")
    await reload();blocked=await state();assert not blocked['resume_pending'] and '無法保留續玩' in blocked['checkpoint_status']
    engine=[v for v in logs if 'SCRIPT ERROR' in v or v.startswith('ERROR:')];assert not errors and not engine,(errors,engine)
    results[orientation]={'passed':['real wave-three autosave and near-immediate reload','spent refresh and exact offers survive page reload','health and growth preserved','earned gem and arranged graph survive second reload','no repeated award','first and rapid second clear taps preserve saved progress; later explicit confirm clears it','touch scrolling cancels mature deletion and next clear action only rearms','orientation change cancels mature deletion and first returning tap only rearms','short landscape keeps actions visible while real touch scroll preserves progress','externally removed progress stays absent without writes and resumes when restored','externally changed valid checkpoint refreshes preview before deliberate resume','temporary read denial permits repeated retry and resumes after access returns','blocked deletion shows inline error, preserves save, allows resume and deliberate retry','explicit cancel preserves save and next clear tap only rearms','real five-second confirmation expiry preserves saved bytes and requires rearming','focus interruption cancels mature confirmation; first returning touch preserves saved bytes','corrupt primary recovers validated browser backup','quota and blocked storage fail visibly without claiming saved'],'saved':saved,'restored':restored,'second':second,'pageerrors':errors,'engine_errors':engine,'limits':'Chromium WebGL local storage; not iPad Safari hardware or sudden OS termination. Saves safe intermissions, not active combat.'}
    print(orientation,'CHECKPOINT PASS',flush=True);await context.close()
  finally:await browser.close();server.shutdown()
 (REPORT/f'browser-{args.label}.json').write_text(json.dumps(results,ensure_ascii=False,indent=2))
asyncio.run(main())

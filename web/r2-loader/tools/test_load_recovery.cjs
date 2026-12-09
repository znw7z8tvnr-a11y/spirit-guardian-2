const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'..'),script=fs.readFileSync(path.join(root,'source/load-recovery.js'),'utf8');
class Element {
 constructor(tag){this.tagName=tag.toUpperCase();this.children=[];this.style={};this.attributes={};this.listeners={};this.disabled=false;this._text='';}
 set textContent(value){this.children=[];this._text=String(value)}
 get textContent(){return this._text+this.children.map(x=>x.textContent).join('')}
 setAttribute(key,value){this.attributes[key]=String(value)}
 appendChild(node){this.children.push(node);return node}
 addEventListener(type,fn){(this.listeners[type]??=[]).push(fn)}
 queuedClick(){for(const fn of this.listeners.click??[])fn()}
}
function fixture(){
 const state={reloads:0,storage:0,network:0,fail:false};
 const blocked=()=>{state.storage++;throw new Error('Storage must remain untouched')};
 const context={document:{createElement:tag=>new Element(tag)},location:{reload(){state.reloads++;if(state.fail)throw new Error('navigation blocked')}},localStorage:{getItem:blocked,setItem:blocked,removeItem:blocked,clear:blocked},fetch(){state.network++;throw new Error('No extra retries')}};
 vm.createContext(context);vm.runInContext(script,context);return {api:context.SGLoadRecovery,state,container:new Element('div'),scope:context};
}
(async()=>{
const passed=[];const {api,state,container}=fixture();
assert.equal(state.reloads,0);assert.equal(state.network,0);assert.equal(api.show(null),null);passed.push('initialization and absent container trigger no reload or extra download');
let button=api.show(container);assert(container.textContent.includes('載入失敗'));assert(container.textContent.includes('不會主動清除'));assert.equal(button.textContent,'重新載入');assert.equal(container.attributes.role,'alert');assert.equal(button.type,'button');assert.equal(button.style.minHeight,'48px');passed.push('Chinese accessible failure message and touch-sized manual action');
api.show(container);assert.equal(container.children.filter(x=>x.tagName==='BUTTON').length,1);assert.equal(state.reloads,0);button=container.children.at(-1);passed.push('repeated failure display has one action and does not auto-reload');
button.queuedClick();button.queuedClick();assert.equal(state.reloads,1);assert(button.disabled);passed.push('rapid or stale queued clicks reload only once');
button=api.show(container);assert(button.disabled);button.queuedClick();assert.equal(state.reloads,1);passed.push('later failure callbacks cannot re-enable an already pending reload');
assert.equal(state.storage,0);assert.equal(state.network,0);passed.push('recovery touches neither browser storage nor network retries');
const blocked=fixture();blocked.state.fail=true;let retry=blocked.api.show(blocked.container);retry.queuedClick();assert.equal(blocked.state.reloads,1);assert(!retry.disabled);assert(blocked.container.textContent.includes('重新整理'));blocked.state.fail=false;retry.queuedClick();assert.equal(blocked.state.reloads,2);assert(retry.disabled);passed.push('blocked navigation explains manual refresh and permits another deliberate attempt');
const html=fs.readFileSync(path.join(root,'dist/index.html'),'utf8');assert(html.indexOf('src="load-recovery.js"')<html.indexOf('src="index.js"'));assert(html.includes('SGLoadRecovery.show(statusNotice)'));assert(html.includes('startGame(')&&html.includes('displayFailureNotice'));passed.push('exported failure handler calls recovery after the module loads');
const engine=fs.readFileSync(path.join(root,'dist/index.js'),'utf8');
const preStart=engine.indexOf('const Preloader ='),preEnd=engine.indexOf('\n/**\n * An object used to configure',preStart);assert(preStart>=0&&preEnd>preStart);
const handler=html.match(/function displayFailureNotice\(err\) \{[\s\S]*?\n\t\}/)[0];
const integrated=fixture();let attempts=0;const delays=[];
Object.assign(integrated.scope,{Response,ReadableStream,console:{error(){}},fetch:async()=>{attempts++;return new Response('unavailable',{status:503})},setTimeout(fn,delay){delays.push(delay);queueMicrotask(fn)},statusNotice:integrated.container,initializing:true,setStatusMode(mode){assert.equal(mode,'notice')},setStatusNotice(text){integrated.container.textContent=text}});
vm.runInContext(engine.slice(preStart,preEnd)+'\nglobalThis.PreloaderUnderTest=Preloader;\n'+handler+'\nglobalThis.failureUnderTest=displayFailureNotice;',integrated.scope);
await new integrated.scope.PreloaderUnderTest().loadPromise('index.wasm',37700666,true).catch(integrated.scope.failureUnderTest);
assert.equal(attempts,4);assert.deepEqual(delays,[1000,1000,1000]);assert(integrated.container.textContent.includes('載入失敗'));assert.equal(integrated.scope.initializing,false);assert.equal(integrated.state.reloads,0);passed.push('real Godot preloader exhausts exactly four attempts before the actual HTML recovery handler');
vm.runInContext('globalThis.SGLoadRecovery=undefined;',integrated.scope);integrated.scope.failureUnderTest(new Error('script absent'));assert(integrated.container.textContent.includes('重新整理'),integrated.container.textContent);assert.equal(integrated.state.reloads,0);passed.push('missing recovery script retains a Chinese browser-refresh fallback');
console.log(JSON.stringify({passed,failures:[],limit:'Node DOM test double and exported-handler checks; not rendered-browser or iPad Safari validation'}));

})().catch(error=>{console.error(error);process.exit(1)});

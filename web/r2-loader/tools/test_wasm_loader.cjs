const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),crypto=require('node:crypto');
const path=require('node:path'),root=path.resolve(__dirname,'..');
const fflate=require(path.join(root,'vendor/fflate-0.8.2.js'));
const packed=fs.readFileSync(path.join(root,'source/index.wasm.gz'));
const raw=fflate.gunzipSync(packed),expected=JSON.parse(fs.readFileSync(path.join(root,'WASM_RUNTIME.json')));
const script=fs.readFileSync(path.join(root,'source/wasm-loader.js'),'utf8');
function fixture(streaming,slow=false){
 const state={mode:'gzip',seen:[],arrayBuffers:0,cancelled:0};
 const original=async(input,init)=>{
  const url=input instanceof Request?input.url:String(input);state.seen.push(url);
  if(!url.includes('index.wasm.gz'))return new Response('pass-through');
  if(input instanceof Request)assert.equal(input.headers.get('X-Test'),'preserved');
  if(state.mode==='missing')return new Response('missing',{status:404});
  const data=state.mode==='raw'?raw:state.mode==='corrupt'?new Uint8Array([1,2,3]):state.mode==='truncated'?packed.subarray(0,20):packed;
  let offset=0,cancelled=false;
  const body=new ReadableStream({async pull(c){if(slow)await new Promise(setImmediate);if(cancelled)return;if(offset>=data.length){c.close();return}const size=offset<3?1:65536;const end=Math.min(offset+size,data.length);c.enqueue(data.subarray(offset,end));offset=end},cancel(){cancelled=true;state.cancelled++}});
  const response=new Response(body);const read=response.arrayBuffer.bind(response);
  response.arrayBuffer=()=>{state.arrayBuffers++;if(streaming)throw new Error('Streaming must not buffer the source response');return read()};
  return response;
 };
 const scope={fetch:original,location:{href:'https://example.test/'},URL,Request,Response,Uint8Array,fflate};
 if(streaming){scope.ReadableStream=ReadableStream;scope.DecompressionStream=DecompressionStream;}
 vm.createContext(scope);vm.runInContext(script,scope);return {scope,state};
}
async function verify(response){assert.equal(response.headers.get('Content-Type'),'application/wasm');const bytes=new Uint8Array(await response.arrayBuffer());assert.equal(bytes.byteLength,expected.bytes);assert.equal(crypto.createHash('sha256').update(bytes).digest('hex'),expected.sha256);assert(WebAssembly.validate(bytes));}
(async()=>{
 const passed=[];
 for(const streaming of [false,true]){
  const {scope,state}=fixture(streaming),label=streaming?'native-stream':'JS-fallback';
  await verify(await scope.fetch('index.wasm'));assert(state.seen.at(-1).endsWith('index.wasm.gz'));passed.push(label+': split-header gzip restores byte-identical valid WebAssembly');
  state.mode='raw';await verify(await scope.fetch('index.wasm'));passed.push(label+': already decoded upstream payload preserved');
  state.mode='gzip';await verify(await scope.fetch(new Request('https://example.test/index.wasm?version=1',{headers:{'X-Test':'preserved'}})));assert(state.seen.at(-1).endsWith('.wasm.gz?version=1'));passed.push(label+': Request headers, query and MIME preserved');
  assert.equal(await(await scope.fetch('index.js')).text(),'pass-through');assert.equal(await(await scope.fetch('https://other.test/index.wasm')).text(),'pass-through');assert.equal(await(await scope.fetch('index.wasm',{method:'POST'})).text(),'pass-through');passed.push(label+': unrelated, cross-origin and non-GET fetches untouched');
  state.mode='missing';assert.equal((await scope.fetch('index.wasm')).status,404);passed.push(label+': HTTP failure remains failure');
  for(const mode of ['corrupt','truncated']){state.mode=mode;let failed=false;try{const r=await scope.fetch('index.wasm');await r.arrayBuffer()}catch{failed=true}assert(failed,mode)}passed.push(label+': corrupt and truncated engine reject');
  if(streaming){assert.equal(state.arrayBuffers,0);passed.push('native-stream: no source arrayBuffer call');const slow=fixture(true,true);const r=await slow.scope.fetch('index.wasm');await r.body.cancel('cancel-test');await new Promise(setImmediate);assert(slow.state.cancelled>0);passed.push('native-stream: cancellation reaches compressed source');}
 }
 const {scope}=fixture(true);const compiled=await WebAssembly.compileStreaming(await scope.fetch('index.wasm'));assert(compiled instanceof WebAssembly.Module);passed.push('native-stream: WebAssembly streaming compilation succeeds');
 const html=fs.readFileSync(path.join(root,'dist/index.html'),'utf8');assert(html.indexOf('src="fflate-0.8.2.js"')<html.indexOf('src="wasm-loader.js"'));assert(html.indexOf('src="wasm-loader.js"')<html.indexOf('src="index.js"'));passed.push('loader precedes engine startup');
 console.log(JSON.stringify({passed,failures:[],runtime:expected,limit:'Node-based stream and fallback validation, not browser or iPad Safari gameplay'}));
})().catch(e=>{console.error(e);process.exit(1)});

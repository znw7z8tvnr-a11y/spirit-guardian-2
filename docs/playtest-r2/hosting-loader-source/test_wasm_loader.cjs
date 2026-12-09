const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),crypto=require('node:crypto');
const path=require('node:path');const root=path.resolve(__dirname,'..');
const fflate=require(path.join(root,'vendor/fflate-0.8.2.js'));
const packed=fs.readFileSync(path.join(root,'source/index.wasm.gz'));
const expected=JSON.parse(fs.readFileSync(path.join(root,'WASM_RUNTIME.json')));
let mode='gzip',seen=[];
const original=async(input,init)=>{
 const url=input instanceof Request?input.url:String(input);seen.push(url);
 if(!url.includes('index.wasm.gz'))return new Response('pass-through');
 if(input instanceof Request)assert.equal(input.headers.get('X-Test'),'preserved');
 if(mode==='missing')return new Response('missing',{status:404});
 if(mode==='corrupt')return new Response(new Uint8Array([1,2,3]));
 return new Response(mode==='raw'?fflate.gunzipSync(packed):packed);
};
const scope={fetch:original,location:{href:'https://example.test/'},URL,Request,Response,Uint8Array,fflate};vm.createContext(scope);
vm.runInContext(fs.readFileSync(path.join(root,'source/wasm-loader.js'),'utf8'),scope);
(async()=>{
 const passed=[];
 const verify=async(res)=>{assert.equal(res.headers.get('Content-Type'),'application/wasm');const bytes=new Uint8Array(await res.arrayBuffer());assert.equal(bytes.byteLength,expected.bytes);assert.equal(crypto.createHash('sha256').update(bytes).digest('hex'),expected.sha256);assert(WebAssembly.validate(bytes));};
 await verify(await scope.fetch('index.wasm'));assert(seen.at(-1).endsWith('index.wasm.gz'));passed.push('gzip restores byte-identical valid WebAssembly and MIME type');
 mode='raw';await verify(await scope.fetch('index.wasm'));passed.push('already decompressed upstream content also preserves the engine');
 mode='gzip';await verify(await scope.fetch(new Request('https://example.test/index.wasm?version=1',{headers:{'X-Test':'preserved'}})));assert(seen.at(-1).endsWith('.wasm.gz?version=1'));passed.push('Request headers and query preserved');
 assert.equal(await (await scope.fetch('index.js')).text(),'pass-through');assert.equal(await (await scope.fetch('https://other.test/index.wasm')).text(),'pass-through');passed.push('unrelated and cross-origin resources untouched');
 mode='missing';assert.equal((await scope.fetch('index.wasm')).status,404);passed.push('HTTP failure remains a failure');
 mode='corrupt';let failed=false;try{await scope.fetch('index.wasm')}catch{failed=true}assert(failed);passed.push('corrupt compressed payload rejects');
 const html=fs.readFileSync(path.join(root,'dist/index.html'),'utf8');assert(html.indexOf('src="fflate-0.8.2.js"')<html.indexOf('src="wasm-loader.js"'));assert(html.indexOf('src="wasm-loader.js"')<html.indexOf('src="index.js"'));passed.push('loader precedes engine startup');
 console.log(JSON.stringify({passed,failures:[],runtime:expected,limit:'Node-based fetch adapter validation, not browser or iPad Safari gameplay'}));
})().catch(e=>{console.error(e);process.exit(1)});

/* Load the compressed Godot engine; stream where available, retain the JS fallback. */
(function () {
 "use strict";
 const nativeFetch = globalThis.fetch.bind(globalThis);
 const target = new URL("index.wasm", globalThis.location.href);
 const isWasm = bytes => bytes.length >= 4 && bytes[0] === 0 && bytes[1] === 97 && bytes[2] === 115 && bytes[3] === 109;
 async function engineStream(response) {
  const reader = response.body.getReader();
  const prefix = [], signature = [];
  try {
   while (signature.length < 4) {
    const item = await reader.read();
    if (item.done) break;
    if (!item.value.byteLength) continue;
    prefix.push(item.value);
    for (let i = 0; i < item.value.length && signature.length < 4; i++) signature.push(item.value[i]);
   }
   const raw = isWasm(signature);
   if (!raw && !(signature[0] === 31 && signature[1] === 139)) throw new Error("Invalid Godot engine payload");
   let index = 0, closed = false;
   const release = () => { try { reader.releaseLock(); } catch (_) {} };
   const source = new ReadableStream({
    async pull(controller) {
     if (closed) return;
     if (index < prefix.length) {
      const chunk = prefix[index]; prefix[index++] = null; controller.enqueue(chunk); return;
     }
     try {
      const item = await reader.read();
      if (closed) return;
      if (item.done) { closed = true; release(); controller.close(); }
      else controller.enqueue(item.value);
     } catch (error) { closed = true; release(); controller.error(error); }
    },
    cancel(reason) { closed = true; return reader.cancel(reason).finally(release); }
   });
   return raw ? source : source.pipeThrough(new DecompressionStream("gzip"));
  } catch (error) {
   try { await reader.cancel(error); } catch (_) {}
   try { reader.releaseLock(); } catch (_) {}
   throw error;
  }
 }
 globalThis.fetch = async function (input, init) {
  const url = new URL(input instanceof Request ? input.url : String(input), globalThis.location.href);
  const method = String((init && init.method) || (input instanceof Request ? input.method : "GET")).toUpperCase();
  if (method !== "GET" || url.origin !== target.origin || url.pathname !== target.pathname) return nativeFetch(input, init);
  const compressedUrl = new URL(url.href); compressedUrl.pathname += ".gz";
  const request = input instanceof Request ? new Request(compressedUrl.href, input) : compressedUrl.href;
  const response = await nativeFetch(request, init);
  if (!response.ok) return response;
  if (typeof DecompressionStream === "function" && typeof ReadableStream === "function" && response.body) {
   return new Response(await engineStream(response), {status: 200, headers: {"Content-Type": "application/wasm"}});
  }
  const packed = new Uint8Array(await response.arrayBuffer());
  const bytes = isWasm(packed) ? packed : fflate.gunzipSync(packed);
  return new Response(bytes, {status: 200, headers: {"Content-Type": "application/wasm", "Content-Length": String(bytes.byteLength)}});
 };
}());

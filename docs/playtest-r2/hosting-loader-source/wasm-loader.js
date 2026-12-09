/* Load a compressed Godot engine within the static host asset-size limit. */
(function () {
 "use strict";
 const nativeFetch = globalThis.fetch.bind(globalThis);
 const target = new URL("index.wasm", globalThis.location.href);
 globalThis.fetch = async function (input, init) {
  const url = new URL(input instanceof Request ? input.url : String(input), globalThis.location.href);
  if (url.origin !== target.origin || url.pathname !== target.pathname) return nativeFetch(input, init);
  const compressedUrl = new URL(url.href);
  compressedUrl.pathname += ".gz";
  const request = input instanceof Request ? new Request(compressedUrl.href, input) : compressedUrl.href;
  const response = await nativeFetch(request, init);
  if (!response.ok) return response;
  const packed = new Uint8Array(await response.arrayBuffer());
  const isWasm = packed.length >= 4 && packed[0] === 0 && packed[1] === 97 && packed[2] === 115 && packed[3] === 109;
  const bytes = isWasm ? packed : fflate.gunzipSync(packed);
  return new Response(bytes, {status: 200, headers: {"Content-Type": "application/wasm", "Content-Length": String(bytes.byteLength)}});
 };
}());

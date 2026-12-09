from pathlib import Path
import gzip,hashlib,json,shutil
root=Path(__file__).resolve().parents[1];out=root/'dist'
data=gzip.decompress((root/'source/index.wasm.gz').read_bytes())
expected=json.loads((root/'WASM_RUNTIME.json').read_text())
assert len(data)==expected['bytes'] and hashlib.sha256(data).hexdigest()==expected['sha256']
(out/'index.wasm').unlink(missing_ok=True)
shutil.copy2(root/'source/index.wasm.gz',out/'index.wasm.gz')
shutil.copy2(root/'source/wasm-loader.js',out/'wasm-loader.js')
shutil.copy2(root/'vendor/fflate-0.8.2.js',out/'fflate-0.8.2.js')
shutil.copy2(root/'vendor/fflate-LICENSE.txt',out/'fflate-LICENSE.txt')
html=(root/'source/index.html').read_text()
needle='<script src="index.js"></script>'
assert needle in html
html=html.replace(needle,'<script src="fflate-0.8.2.js"></script>\n\t\t<script src="wasm-loader.js"></script>\n\t\t'+needle)
(out/'index.html').write_text(html)
for name,entry in json.loads((root/'FILES.json').read_text()).items():
 p=out/name
 assert p.stat().st_size==entry['bytes'] and hashlib.sha256(p.read_bytes()).hexdigest()==entry['sha256']
assert all(p.stat().st_size<=25*1024*1024 for p in out.iterdir() if p.is_file())
print('Compressed static build matches verified file hashes and size limit')

"""Test the exact packaged R2 loader and engine without starting a browser."""
import argparse,json,pathlib,shutil,subprocess,tempfile,zipfile
ROOT=pathlib.Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser();p.add_argument('--web-zip',type=pathlib.Path,default=ROOT/'dist/SpiritGuardian-Web-R2-StreamLoad-2026-12-09.zip');args=p.parse_args()
with tempfile.TemporaryDirectory(prefix='sg-loader-') as tmp:
 root=pathlib.Path(tmp);code=ROOT/'web/r2-loader'
 for folder in ['source','tools','vendor','dist']:(root/folder).mkdir()
 for name in ['source/wasm-loader.js','tools/test_wasm_loader.cjs','vendor/fflate-0.8.2.js']:shutil.copy2(code/name,root/name)
 with zipfile.ZipFile(args.web_zip) as z:
  assert z.read('wasm-loader.js')==(root/'source/wasm-loader.js').read_bytes()
  assert z.read('fflate-0.8.2.js')==(root/'vendor/fflate-0.8.2.js').read_bytes()
  for archived,destination in [('index.wasm.gz','source/index.wasm.gz'),('index.html','dist/index.html'),('WASM_RUNTIME.json','WASM_RUNTIME.json')]:
   (root/destination).write_bytes(z.read(archived))
 result=subprocess.run(['node',str(root/'tools/test_wasm_loader.cjs')],text=True,capture_output=True)
 print(result.stdout,end='')
 if result.returncode:print(result.stderr,end='')
 raise SystemExit(result.returncode)

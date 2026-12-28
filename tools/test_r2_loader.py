"""Test packaged R2 loader and optional failure recovery without a browser."""
import argparse,json,pathlib,shutil,subprocess,tempfile,zipfile
from r2_loader_artifact import read_manifest,verify_artifact,verify_reports
ROOT=pathlib.Path(__file__).resolve().parents[1]
manifest=read_manifest(ROOT)
p=argparse.ArgumentParser();p.add_argument('--web-zip',type=pathlib.Path);p.add_argument('--report',type=pathlib.Path);args=p.parse_args()
pinned=args.web_zip is None
if pinned:args.web_zip=ROOT/manifest['artifact'];verify_artifact(args.web_zip,manifest['sha256'],manifest['runtime_sha256'])
work=ROOT/'qa/r2-loader-tmp';work.mkdir(parents=True,exist_ok=True)
with tempfile.TemporaryDirectory(prefix='sg-loader-',dir=work) as tmp:
 root=pathlib.Path(tmp);code=ROOT/'web/r2-loader'
 for folder in ['source','tools','vendor','dist']:(root/folder).mkdir()
 for name in ['source/wasm-loader.js','tools/test_wasm_loader.cjs','vendor/fflate-0.8.2.js']:shutil.copy2(code/name,root/name)
 with zipfile.ZipFile(args.web_zip) as z:
  assert z.read('wasm-loader.js')==(root/'source/wasm-loader.js').read_bytes()
  assert z.read('fflate-0.8.2.js')==(root/'vendor/fflate-0.8.2.js').read_bytes()
  for archived,destination in [('index.wasm.gz','source/index.wasm.gz'),('index.html','dist/index.html'),('index.js','dist/index.js'),('WASM_RUNTIME.json','WASM_RUNTIME.json')]:
   (root/destination).write_bytes(z.read(archived))
  recovery='load-recovery.js' in z.namelist()
  if recovery:
   assert z.read('load-recovery.js')==(code/'source/load-recovery.js').read_bytes()
   for name in ['source/load-recovery.js','tools/test_load_recovery.cjs']:shutil.copy2(code/name,root/name)
 reports={}
 for label,script in [('loader','test_wasm_loader.cjs')]+([('recovery','test_load_recovery.cjs')] if recovery else []):
  result=subprocess.run(['node',str(root/'tools'/script)],text=True,capture_output=True)
  if result.returncode:
   print(result.stdout,end='');print(result.stderr,end='');raise SystemExit(result.returncode)
  reports[label]=json.loads(result.stdout)
 if pinned:verify_reports(reports,manifest['checks'])
 text=json.dumps(reports,ensure_ascii=False)
 if args.report:args.report.parent.mkdir(parents=True,exist_ok=True);args.report.write_text(text+'\n')
 print(text)

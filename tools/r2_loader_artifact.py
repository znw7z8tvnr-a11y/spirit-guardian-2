"""Resolve one pinned loader fixture; refuse unvalidated game or package changes."""
import argparse,hashlib,json,pathlib,re,subprocess,zipfile
ROOT=pathlib.Path(__file__).resolve().parents[1]
CORE_FILES={"index.js","index.wasm.gz","index.pck"}
def read_manifest(root=ROOT):
 data=json.loads((root/'web/r2-loader/batch.json').read_text())
 value=data.get('artifact','');path=pathlib.PurePosixPath(value)
 if len(path.parts)!=2 or path.parts[0]!='dist' or str(path)!=value or not re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9._-]*\.zip',path.name):
  raise ValueError('Loader artifact must be one ZIP directly inside dist/')
 for key,length in [('sha256',64),('godot_tree',40)]:
  if not isinstance(data.get(key),str) or not re.fullmatch('[0-9a-f]{'+str(length)+'}',data[key]):raise ValueError('Invalid '+key)
 checks=data.get('checks')
 if not isinstance(checks,dict) or set(checks)!={'loader','recovery'} or any(type(v) is not int or v<1 for v in checks.values()):raise ValueError('Expected both positive loader and recovery check counts')
 runtime=data.get('runtime_sha256')
 if not isinstance(runtime,dict) or set(runtime)!=CORE_FILES or any(not isinstance(v,str) or not re.fullmatch('[0-9a-f]{64}',v) for v in runtime.values()):raise ValueError('Pin all engine and game payload hashes')
 return data

def verify_artifact(path,expected,runtime):
 with path.open('rb') as f:
  digest=hashlib.file_digest(f,'sha256').hexdigest()
 if digest!=expected:raise ValueError('Loader artifact SHA256 mismatch: '+str(path))
 try:
  with zipfile.ZipFile(path) as archive:
   names=archive.namelist()
   if len(names)!=len(set(names)):raise ValueError('Duplicate ZIP member names')
   bad=archive.testzip()
   if bad:raise ValueError('ZIP CRC failure: '+bad)
   files=json.loads(archive.read('FILES.json'))
   if not isinstance(files,dict) or not CORE_FILES.issubset(files):raise ValueError('Missing runtime file declarations')
   extras=set(names)-set(files)-{'FILES.json','SOURCE.json','WASM_RUNTIME.json','README.md'}
   if extras:raise ValueError('Undeclared assets in ZIP')
   for name,entry in files.items():
    member=pathlib.PurePosixPath(name)
    if member.is_absolute() or '..' in member.parts or str(member)!=name:raise ValueError('Noncanonical ZIP member')
    if not isinstance(entry,dict) or type(entry.get('bytes')) is not int or entry['bytes']<0 or not isinstance(entry.get('sha256'),str) or not re.fullmatch('[0-9a-f]{64}',entry['sha256']):raise ValueError('Invalid file declaration: '+name)
    if archive.getinfo(name).file_size!=entry['bytes']:raise ValueError('ZIP member size mismatch: '+name)
    with archive.open(name) as content:actual=hashlib.file_digest(content,'sha256').hexdigest()
    if actual!=entry['sha256']:raise ValueError('ZIP member digest mismatch: '+name)
    if name in runtime and actual!=runtime[name]:raise ValueError('Engine/game baseline mismatch: '+name)
 except (zipfile.BadZipFile,KeyError) as error:
  raise ValueError('Invalid or incomplete loader ZIP') from error


def check_game_tree(root,expected):
 current=subprocess.run(['git','rev-parse','HEAD:godot'],cwd=root,text=True,capture_output=True,check=True).stdout.strip()
 if current!=expected:raise ValueError('Godot tree changed; run game validation before updating the loader baseline')
 if subprocess.run(['git','diff','--quiet','HEAD','--','godot'],cwd=root).returncode:raise ValueError('Uncommitted Godot changes require game validation')

def prepare(root=ROOT,materialize=False,check_game=True):
 data=read_manifest(root)
 if check_game:check_game_tree(root,data['godot_tree'])
 path=root/data['artifact']
 if not path.exists() and materialize:
  sparse=subprocess.run(['git','config','--bool','core.sparseCheckout'],cwd=root,text=True,capture_output=True).stdout.strip()
  if sparse!='true':raise FileNotFoundError('Artifact missing in full checkout: '+str(path))
  cone=subprocess.run(['git','config','--bool','core.sparseCheckoutCone'],cwd=root,text=True,capture_output=True).stdout.strip()
  if cone=='true':raise ValueError('Use non-cone sparse checkout to fetch only the pinned ZIP')
  subprocess.run(['git','sparse-checkout','add','--','/'+data['artifact']],cwd=root,check=True)
 verify_artifact(path,data['sha256'],data['runtime_sha256'])
 return data

def verify_reports(reports,expected):
 if set(reports)!=set(expected):raise ValueError('Missing or unexpected loader test group')
 for name,count in expected.items():
  row=reports[name]
  if not isinstance(row,dict) or row.get('failures')!=[] or not isinstance(row.get('passed'),list) or len(row['passed'])!=count:raise ValueError('Unexpected result count or failures in '+name)

if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--materialize',action='store_true');args=p.parse_args()
 print(json.dumps(prepare(materialize=args.materialize),indent=2))

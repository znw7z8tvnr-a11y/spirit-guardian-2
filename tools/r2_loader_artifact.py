"""Resolve one pinned loader fixture; refuse unvalidated game or package changes."""
import argparse,hashlib,json,pathlib,re,subprocess
ROOT=pathlib.Path(__file__).resolve().parents[1]
def read_manifest(root=ROOT):
 data=json.loads((root/'web/r2-loader/batch.json').read_text())
 value=data.get('artifact','');path=pathlib.PurePosixPath(value)
 if len(path.parts)!=2 or path.parts[0]!='dist' or str(path)!=value or not re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9._-]*\.zip',path.name):
  raise ValueError('Loader artifact must be one ZIP directly inside dist/')
 for key,length in [('sha256',64),('godot_tree',40)]:
  if not isinstance(data.get(key),str) or not re.fullmatch('[0-9a-f]{'+str(length)+'}',data[key]):raise ValueError('Invalid '+key)
 checks=data.get('checks')
 if not isinstance(checks,dict) or set(checks)!={'loader','recovery'} or any(type(v) is not int or v<1 for v in checks.values()):raise ValueError('Expected both positive loader and recovery check counts')
 return data

def verify_artifact(path,expected):
 with path.open('rb') as f:
  digest=hashlib.file_digest(f,'sha256').hexdigest()
 if digest!=expected:raise ValueError('Loader artifact SHA256 mismatch: '+str(path))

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
 verify_artifact(path,data['sha256'])
 return data

def verify_reports(reports,expected):
 if set(reports)!=set(expected):raise ValueError('Missing or unexpected loader test group')
 for name,count in expected.items():
  row=reports[name]
  if not isinstance(row,dict) or row.get('failures')!=[] or not isinstance(row.get('passed'),list) or len(row['passed'])!=count:raise ValueError('Unexpected result count or failures in '+name)

if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--materialize',action='store_true');args=p.parse_args()
 print(json.dumps(prepare(materialize=args.materialize),indent=2))

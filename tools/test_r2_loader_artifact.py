"""Guard CI selection with real package bytes and real Git tree transitions."""
import hashlib,json,pathlib,subprocess,tempfile,unittest,zipfile,warnings
from r2_loader_artifact import ROOT,read_manifest,verify_artifact,check_game_tree,prepare,verify_reports
class ArtifactTests(unittest.TestCase):
 def setUp(self):
  work=ROOT/'qa/r2-loader-unit';work.mkdir(parents=True,exist_ok=True)
  self.tmp=tempfile.TemporaryDirectory(dir=work);self.root=pathlib.Path(self.tmp.name)
  for directory in ['godot','dist','web/r2-loader']:(self.root/directory).mkdir(parents=True)
  (self.root/'godot/game.txt').write_text('baseline')
  self.artifact=self.root/'dist/fixture.zip';self.files={'index.js':b'engine script','index.wasm.gz':b'compressed engine','index.pck':b'game payload'};self.make_zip()
  self.git('init','-q','-b','main');self.git('config','user.name','Fixture');self.git('config','user.email','fixture@example.test');self.git('add','.');self.git('commit','-qm','baseline')
  self.data={'artifact':'dist/fixture.zip','sha256':hashlib.sha256(self.artifact.read_bytes()).hexdigest(),'godot_tree':self.git('rev-parse','HEAD:godot'),'checks':{'loader':16,'recovery':19},'runtime_sha256':{n:hashlib.sha256(v).hexdigest() for n,v in self.files.items()}}
  self.manifest=self.root/'web/r2-loader/batch.json';self.write();self.git('add','.');self.git('commit','-qm','pin fixture')
 def make_zip(self,declarations=None,extra=None):
  if declarations is None:declarations={n:{'bytes':len(v),'sha256':hashlib.sha256(v).hexdigest()} for n,v in self.files.items()}
  with zipfile.ZipFile(self.artifact,'w') as z:
   for n,v in self.files.items():z.writestr(n,v)
   z.writestr('FILES.json',json.dumps(declarations))
   if extra:z.writestr(*extra)
 def accept_outer_digest(self):
  self.data['sha256']=hashlib.sha256(self.artifact.read_bytes()).hexdigest();self.write()
 def tearDown(self):self.tmp.cleanup()
 def git(self,*args):return subprocess.run(['git',*args],cwd=self.root,text=True,capture_output=True,check=True).stdout.strip()
 def write(self):self.manifest.write_text(json.dumps(self.data))
 def test_valid_manifest_and_actual_fixture(self):
  self.assertEqual(read_manifest(self.root),self.data);self.assertEqual(prepare(self.root),self.data)
 def test_reject_noncanonical_or_outside_artifact_paths(self):
  for value in ['/dist/a.zip','../a.zip','dist/../a.zip','dist/./a.zip','other/a.zip','dist/nested/a.zip','dist/a.txt','dist/a;bad.zip',r'dist\a.zip']:
   with self.subTest(path=value):
    self.data['artifact']=value;self.write()
    with self.assertRaises(ValueError):read_manifest(self.root)
 def test_reject_invalid_identity_and_missing_test_groups(self):
  for key,value in [('sha256','0'*63),('sha256',None),('godot_tree','x'*40),('checks',{'loader':16}),('checks',{'loader':16,'recovery':True}),('checks',{'loader':16,'recovery':0})]:
   with self.subTest(key=key,value=value):
    original=self.data[key];self.data[key]=value;self.write()
    with self.assertRaises(ValueError):read_manifest(self.root)
    self.data[key]=original
 def test_corrupt_existing_fixture_is_never_silently_replaced(self):
  self.artifact.write_bytes(b'corrupt')
  with self.assertRaises(ValueError):prepare(self.root,materialize=True)
  self.assertEqual(self.artifact.read_bytes(),b'corrupt')
 def test_missing_full_checkout_fixture_fails(self):
  self.artifact.unlink()
  with self.assertRaises(FileNotFoundError):prepare(self.root,materialize=True)
 def test_real_sparse_checkout_materializes_only_pinned_fixture(self):
  self.git('sparse-checkout','init','--no-cone');self.git('sparse-checkout','set','--no-cone','/web/')
  self.assertFalse(self.artifact.exists());prepare(self.root,materialize=True)
  self.assertTrue(self.artifact.exists());self.assertFalse((self.root/'godot/game.txt').exists())
 def test_cone_checkout_cannot_fetch_the_entire_artifact_directory(self):
  self.git('sparse-checkout','init','--cone');self.git('sparse-checkout','set','web')
  self.assertFalse(self.artifact.exists())
  with self.assertRaises(ValueError):prepare(self.root,materialize=True)
  self.assertFalse(self.artifact.exists())
 def test_committed_game_change_requires_new_validation(self):
  (self.root/'godot/game.txt').write_text('changed');self.git('add','godot');self.git('commit','-qm','game change')
  with self.assertRaises(ValueError):prepare(self.root)
 def test_uncommitted_game_change_also_fails(self):
  (self.root/'godot/game.txt').write_text('uncommitted')
  with self.assertRaises(ValueError):prepare(self.root)
 def test_repacked_game_payload_cannot_change_the_pinned_baseline(self):
  self.files['index.pck']=b'other game';self.make_zip();self.accept_outer_digest()
  with self.assertRaisesRegex(ValueError,'baseline mismatch'):prepare(self.root)
 def test_incorrect_internal_hash_cannot_hide_behind_updated_outer_hash(self):
  declarations={n:{'bytes':len(v),'sha256':hashlib.sha256(v).hexdigest()} for n,v in self.files.items()};declarations['index.js']['sha256']='0'*64
  self.make_zip(declarations);self.accept_outer_digest()
  with self.assertRaisesRegex(ValueError,'digest mismatch'):prepare(self.root)
 def test_incorrect_internal_size_fails(self):
  declarations={n:{'bytes':len(v),'sha256':hashlib.sha256(v).hexdigest()} for n,v in self.files.items()};declarations['index.js']['bytes']+=1
  self.make_zip(declarations);self.accept_outer_digest()
  with self.assertRaisesRegex(ValueError,'size mismatch'):prepare(self.root)
 def test_duplicate_members_fail(self):
  with warnings.catch_warnings():
   warnings.simplefilter('ignore',UserWarning);self.make_zip(extra=('index.js',b'duplicate'))
  self.accept_outer_digest()
  with self.assertRaisesRegex(ValueError,'Duplicate'):prepare(self.root)
 def test_undeclared_asset_fails(self):
  self.make_zip(extra=('unlisted.js',b'new script'));self.accept_outer_digest()
  with self.assertRaisesRegex(ValueError,'Undeclared'):prepare(self.root)
 def test_crc_error_is_detected_even_with_matching_outer_digest(self):
  raw=self.artifact.read_bytes();raw=raw.replace(b'engine script',b'engine scripX',1);self.artifact.write_bytes(raw);self.accept_outer_digest()
  with self.assertRaisesRegex(ValueError,'CRC'):prepare(self.root)
 def test_missing_core_declaration_fails(self):
  self.files.pop('index.pck');self.make_zip();self.accept_outer_digest()
  with self.assertRaisesRegex(ValueError,'Missing runtime'):prepare(self.root)
 def test_missing_runtime_pins_are_rejected(self):
  self.data['runtime_sha256'].pop('index.pck');self.write()
  with self.assertRaisesRegex(ValueError,'Pin all'):read_manifest(self.root)
 def test_complete_report_counts_pass(self):
  reports={k:{'passed':['check']*n,'failures':[]} for k,n in self.data['checks'].items()};verify_reports(reports,self.data['checks'])
 def test_missing_or_extra_report_group_fails(self):
  for reports in [{'loader':{'passed':['check']*16,'failures':[]}},{'loader':{},'recovery':{},'extra':{}}]:
   with self.subTest(groups=list(reports)):
    with self.assertRaises(ValueError):verify_reports(reports,self.data['checks'])
 def test_report_must_explicitly_confirm_no_failures(self):
  reports={k:{'passed':['check']*n,'failures':[]} for k,n in self.data['checks'].items()}
  for value in [None,'',0]:
   with self.subTest(value=value):
    reports['recovery']['failures']=value
    with self.assertRaises(ValueError):verify_reports(reports,self.data['checks'])
  reports['recovery'].pop('failures')
  with self.assertRaises(ValueError):verify_reports(reports,self.data['checks'])
 def test_wrong_count_or_failed_case_cannot_pass(self):
  reports={k:{'passed':['check']*n,'failures':[]} for k,n in self.data['checks'].items()}
  reports['recovery']['passed'].pop()
  with self.assertRaises(ValueError):verify_reports(reports,self.data['checks'])
  reports['recovery']['passed'].append('check');reports['recovery']['failures'].append('failure')
  with self.assertRaises(ValueError):verify_reports(reports,self.data['checks'])
if __name__=='__main__':unittest.main()

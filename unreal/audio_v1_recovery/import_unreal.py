"""UE 5.5 editor-only. Imports exact, verified WAVs in batches, never overwrites.
Set RAGNAROK_AUDIO_SOURCE to the extracted pack. Optional RAGNAROK_AUDIO_SET:
 music | voices/pl | voices/en | voices/nb | vocalizations | sfx | any prefix.
Defaults to music only. Run only with no heavy production worker active.
"""
import hashlib,json,os,re
from pathlib import Path
import unreal
root=Path(os.environ['RAGNAROK_AUDIO_SOURCE']).resolve()
selector=os.getenv('RAGNAROK_AUDIO_SET','music').strip('/')
index=json.loads((root/'file_index.json').read_text(encoding='utf-8'))
rows=[r for r in index['files'] if selector=='all' or r['path'].startswith(selector+'/')]
if not rows: raise RuntimeError('No matching audio files')
lib=unreal.EditorAssetLibrary;tools=unreal.AssetToolsHelpers.get_asset_tools()
saved=Path(unreal.Paths.project_saved_dir())/'Migration'/'AudioV1';saved.mkdir(parents=True,exist_ok=True)
ledger=saved/'receipts.json'; receipts=json.loads(ledger.read_text()) if ledger.exists() else {}
for row in rows:
 rel=row['path']; path=(root/rel).resolve()
 if not path.is_relative_to(root) or not re.fullmatch(r'[a-z0-9_/]+\.wav',rel):raise RuntimeError('Invalid input '+rel)
 if hashlib.sha256(path.read_bytes()).hexdigest()!=row['sha256']:raise RuntimeError('SHA mismatch '+rel)
 dest='/Game/Ragnarok/Audio/PackV1/'+str(Path(rel).parent); asset=dest+'/'+Path(rel).stem
 if lib.does_asset_exist(asset):
  old=receipts.get(rel,{});obj=lib.load_asset(asset)
  if old.get('sha256')!=row['sha256'] or old.get('package')!=asset or not isinstance(obj,unreal.SoundWave):raise RuntimeError('Unverified existing asset: '+asset)
  continue
 task=unreal.AssetImportTask()
 for k,v in {'filename':str(path),'destination_path':dest,'destination_name':Path(rel).stem,'automated':True,'replace_existing':False,'save':True}.items():task.set_editor_property(k,v)
 tools.import_asset_tasks([task]);obj=lib.load_asset(asset)
 if not isinstance(obj,unreal.SoundWave):raise RuntimeError('Import did not create SoundWave: '+asset)
 if not lib.save_loaded_asset(obj,only_if_is_dirty=False):raise RuntimeError('Save failed '+asset)
 receipts[rel]={'sha256':row['sha256'],'package':asset,'status':'imported_not_listened'}
 tmp=ledger.with_suffix('.tmp');tmp.write_text(json.dumps(receipts,indent=2));tmp.replace(ledger)
 unreal.log('RAGNAROK_AUDIO_IMPORTED '+rel)
unreal.log('RAGNAROK_AUDIO_BATCH_COMPLETE: '+str(len(rows))+' selected; runtime mix pending')

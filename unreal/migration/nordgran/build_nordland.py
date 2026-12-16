"""Build the opt-in board in a clean, isolated RagnarokUnreal checkout. Run inside UE 5.5."""
from pathlib import Path
import hashlib, json, os, runpy, traceback

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1] / 'RagnarokUnreal'
WORLD = '/Game/Ragnarok/Maps/Nordland'
LAND = '/Game/Ragnarok/Environment/Nordland_v01'
MARKERS = '/Game/Ragnarok/Materials/M_BoardVertex'
PINS = json.loads((HERE.parent/'assets.json').read_text())
HEIGHTS = json.loads((HERE/'heights.json').read_text())

def require(ok, message):
    if not ok:
        raise RuntimeError('Nordland | '+message)

def verify():
    for line in (HERE/'SHA256.txt').read_text().splitlines():
        sha, filename = line.split('  ',1)
        require(hashlib.sha256((HERE/filename).read_bytes()).hexdigest()==sha, filename)
    require(len(HEIGHTS['centers'])==len(HEIGHTS['tops'])==900,'height array')
    selected = {}
    for item in PINS['assets']:
        path = Path(item['source'])
        if path.parts[3] not in ('board','characters','terrain','landmarks'):
            continue
        data = (HERE.parents[2]/path).read_bytes()
        sha = hashlib.sha1(('blob %d'%len(data)).encode()+bytes([0])+data).hexdigest()
        require(sha==item['git_blob'] and len(data)==item['bytes'],str(path))
        selected[path.stem] = item
        del data
    require(set(selected)==set('rocks dwalin einheriar walkirie die counter loki_prison loki_chains'.split()),'allowlist')
    return selected

def pick(names, tokens):
    if len(names)==1:
        return names[0]
    for token in tokens:
        matches = [p for p in names if token in p.split('.')[-1].lower()]
        if len(matches)==1:
            return matches[0]
    raise RuntimeError('Ambiguous mesh, inspect receipt: '+str(names))

def orientation(size, center):
    # Blender coordinates increase along q and r. Account for swapped/mirrored FBX axes.
    dx,dy,dz=HEIGHTS['dims']
    require(abs(size.z-dz)<2 and abs(center.x)>2800 and abs(center.y)>2800,'FBX origin or vertical axis')
    sx=1 if center.x>0 else -1
    sy=1 if center.y>0 else -1
    if abs(size.x-dx)<2 and abs(size.y-dy)<2:
        return (0,sx,sy)
    require(abs(size.x-dy)<2 and abs(size.y-dx)<2,'FBX scale or axis')
    return (90,sx,-sy)

def build():
    import unreal as ue
    lib=ue.EditorAssetLibrary
    levels=ue.get_editor_subsystem(ue.LevelEditorSubsystem)
    actors=ue.get_editor_subsystem(ue.EditorActorSubsystem)
    tools=ue.AssetToolsHelpers.get_asset_tools()
    edit=ue.MaterialEditingLibrary
    local=Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir())).resolve()
    require(local==PROJECT.resolve() and hasattr(ue,'RagnarokScenery'),'build the editor target in the matching checkout first')
    require(not lib.does_asset_exist(WORLD),'preserved existing map '+WORLD)
    require(not ue.EditorLoadingAndSavingUtils.get_dirty_map_packages() and
            not ue.EditorLoadingAndSavingUtils.get_dirty_content_packages(),'save pending edits first')
    selected=verify()
    saved=local/'Saved'/'Migration'
    saved.mkdir(parents=True,exist_ok=True)
    progress=saved/'nordland.json'
    state={'status':'running','engine':ue.SystemLibrary.get_engine_version(),
           'map':WORLD,'source':PINS['source_commit'],'visual_review':'pending','pie':'pending'}
    if progress.exists():
        prev=json.loads(progress.read_text())
        require(prev['source']==state['source'],'incompatible progress')
        for k in ('tree','ground'):
            if k in prev:state[k]=prev[k]
    def record():
        tmp=progress.with_suffix('.tmp')
        tmp.write_text(json.dumps(state,indent=2))
        tmp.replace(progress)
    def setting(obj, **props):
        require(obj is not None,'missing UE object')
        for k,v in props.items():obj.set_editor_property(k,v)
        return obj
    def save(obj):
        require(lib.save_loaded_asset(obj,False),'save '+obj.get_path_name())
    def shader(package, lit):
        if lib.does_asset_exist(package):
            obj=lib.load_asset(package)
            require(isinstance(obj,ue.Material) and package==MARKERS,'material conflict')
            return obj
        dest,name=package.rsplit('/',1)
        obj=tools.create_asset(name,dest,ue.Material,ue.MaterialFactoryNew())
        setting(obj,two_sided=True)
        if not lit:setting(obj,shading_model=ue.MaterialShadingModel.MSM_UNLIT)
        vc=edit.create_material_expression(obj,ue.MaterialExpressionVertexColor,-360,0)
        prop=ue.MaterialProperty.MP_BASE_COLOR if lit else ue.MaterialProperty.MP_EMISSIVE_COLOR
        require(edit.connect_material_property(vc,'',prop),'vertex colors')
        edit.recompile_material(obj)
        save(obj)
        return obj
    def spawn(cls,pos=(0,0,0),yaw=0,pitch=0):
        obj=actors.spawn_actor_from_class(cls,ue.Vector(*pos),ue.Rotator(yaw=yaw,pitch=pitch,roll=0))
        require(obj is not None,'spawn '+str(cls))
        return obj
    def glbs():
        prev=dict(os.environ)
        try:
            os.environ.update(RAGNAROK_SOURCE=str(HERE.parents[2]),RAGNAROK_IMPORT_SET='nordland')
            batch=runpy.run_path(str(HERE.parent/'import_assets.py'))['result']
            rows=batch['results']
        finally:
            for k in ['RAGNAROK_SOURCE','RAGNAROK_IMPORT_SET']:
                if k in prev:os.environ[k]=prev[k]
                else:os.environ.pop(k,None)
        results={}
        for row in rows:
            key=Path(row['source']).stem
            require(all(p.startswith(selected[key]['destination']+'/') for p in row['packages']),key)
            results[key]=row
        require(set(results)==set(selected),'receipt set')
        return results, batch["spruce"]
    def ground():
        require(not lib.does_directory_exist(LAND),'inspect previous terrain import')
        opts=setting(ue.FbxImportUI(),automated_import_should_detect_type=False,
                     mesh_type_to_import=ue.FBXImportType.FBXIT_STATIC_MESH,
                     original_import_type=ue.FBXImportType.FBXIT_STATIC_MESH,
                     import_mesh=True,import_materials=False,import_textures=False,import_as_skeletal=False)
        setting(opts.get_editor_property('static_mesh_import_data'),build_nanite=False,
                auto_generate_collision=False,generate_lightmap_u_vs=False,
                vertex_color_import_option=ue.VertexColorImportOption.REPLACE)
        task=setting(ue.AssetImportTask(),filename=str(HERE/'SM_Nordland.fbx'),destination_path=LAND,
                     options=opts,automated=True,replace_existing=False,save=False)
        tools.import_asset_tasks([task])
        result=[o for o in task.get_objects() if isinstance(o,ue.StaticMesh)]
        require(len(result)==1 and result[0].get_path_name().startswith(LAND+'/'),'terrain import')
        obj=result[0]
        obj.set_material(0,shader(LAND+'/M_Nordland',True))
        save(obj)
        return obj
    try:
        record()
        forest=runpy.run_path(str(HERE/'forest.py'))
        def component(key,folder,create):
            stamp=hashlib.sha256((HERE/'SHA256.txt').read_bytes()).hexdigest()
            if key in state:
                row=state[key]
                require(row['digest']==stamp and row['path'].startswith(folder+'/'),key+' receipt')
                obj=lib.load_asset(row['path'])
                require(isinstance(obj,ue.StaticMesh),key+' missing')
            else:
                obj=create()
                state[key]={'path':obj.get_path_name(),'digest':stamp}
                record()
            return obj
        land=component('ground',LAND,ground)
        bounds=land.get_bounds()
        yaw,sx,sy=orientation(bounds.box_extent*2.0,bounds.origin)
        results,tree_path=glbs()
        require(tree_path==forest['OBJECT'],'unexpected spruce')
        spruce=forest['validate'](ue, lib.load_asset(tree_path))
        state['tree']={'path':tree_path,'digest':hashlib.sha256((HERE/'SHA256.txt').read_bytes()).hexdigest()}
        record()
        def entries(key,kind):
            return [p for p,cls in results[key]['classes'].items() if cls==kind]
        def model(key):
            kind='StaticMesh' if key=='rocks' else 'SkeletalMesh'
            names=entries(key,kind)
            path=pick(names,('rockfar','rockmid','rocknear') if key=='rocks' else ('body','near','lod0'))
            obj=lib.load_asset(path)
            require(isinstance(obj,getattr(ue,kind)),path)
            state[key]=path
            return obj
        rock=model('rocks')
        dwarf=model('dwalin')
        warrior=model('einheriar')
        def idle(key,obj):
            clips=[p for p in entries(key,'AnimSequence') if 'idle' in p.lower().split('.')[-1]]
            if len(clips)==1:
                clip=lib.load_asset(clips[0])
                if clip and clip.get_editor_property('skeleton')==obj.get_editor_property('skeleton'):
                    return clip
            ue.log_warning('Nordland | pose only, no unique matching idle for '+key)
            return None
        shader(MARKERS,False)
        require(levels.new_level(WORLD),'new map')
        tile=spawn(ue.StaticMeshActor,yaw=yaw)
        comp=tile.get_component_by_class(ue.StaticMeshComponent)
        comp.set_mobility(ue.ComponentMobility.MOVABLE)
        require(comp.set_static_mesh(land),'terrain assignment')
        comp.set_collision_enabled(ue.CollisionEnabled.NO_COLLISION)
        tile.set_actor_scale3d(ue.Vector(sx,sy,1))
        comp.set_mobility(ue.ComponentMobility.STATIC)
        tile.set_actor_label('Nordland | 722')
        art=spawn(ue.RagnarokScenery)
        setting(art,seats=HEIGHTS['centers'],tops=HEIGHTS['tops'],spruce=spruce,outcrop=rock,
                dwalin_model=dwarf,warrior_model=warrior,dwalin_idle=idle('dwalin',dwarf),
                warrior_idle=idle('einheriar',warrior))
        sun=spawn(ue.DirectionalLight,(3600,3400,4000),-35,-52)
        light=sun.get_component_by_class(ue.DirectionalLightComponent)
        light.set_mobility(ue.ComponentMobility.MOVABLE)
        light.set_intensity(5.0)
        sky=spawn(ue.SkyLight,(3900,3300,900))
        sky_light=sky.get_component_by_class(ue.SkyLightComponent)
        sky_light.set_mobility(ue.ComponentMobility.MOVABLE)
        sky_light.set_intensity(0.65)
        spawn(ue.SkyAtmosphere)
        require(levels.save_current_level(),'map save')
        state.update(status='saved_pending_pie',imports=sorted(results),orientation=[yaw,sx,sy])
        record()
        ue.log('NORDLAND_MAP_SAVED '+WORLD+' | Play in Editor required')
    except Exception:
        state.update(status='incomplete',error=traceback.format_exc())
        record()
        raise

if __name__ != 'nordland_test':
    build()

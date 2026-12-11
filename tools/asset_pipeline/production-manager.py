#!/usr/bin/env python3
"""Sequential production supervisor. Never bypass Codex approvals."""
import os, json, subprocess, sys, time, hashlib
from pathlib import Path
import fcntl
R=Path(os.environ.get("VIKING_REPO",Path.home()/"Viking-Gods"))
P=Path(os.environ.get("PROCEDURA_HOME",Path.home()/"Procedura"))
W=Path(os.environ.get("VIKING_WORK",Path.home()/"Viking-Production"))
T=R/"tools/asset_pipeline"
W.mkdir(parents=True,exist_ok=True)
(W/"logs").mkdir(exist_ok=True)
(W/"completed").mkdir(exist_ok=True)
lock=(W/"production.lock").open("a")
fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
state=W/"production-status.json"
def run(args,cwd=R,**kw):
    return subprocess.run(args,cwd=cwd,check=True,**kw)
def record(job,status,**extra):
    d=json.loads(state.read_text()) if state.exists() else {}
    print(f"{job}: {status}",flush=True)
    d[job]={"status":status,"time":time.time(),**extra}
    tmp=state.with_suffix(".tmp");tmp.write_text(json.dumps(d,indent=2));tmp.replace(state)
def git(*args):
    return subprocess.check_output(["git",*args],cwd=R,text=True).strip()
def changed():
    return set(git("diff","--name-only","HEAD").splitlines()) | set(git("ls-files","--others","--exclude-standard").splitlines())
def save_json(path,data):
    tmp=path.with_suffix(".tmp")
    tmp.write_text(json.dumps(data,indent=2))
    tmp.replace(path)
def main():
    deferred=[]
    external_art_jobs={"weapons/sword","weapons/axe","weapons/bow","weapons/arrows"}
    repairs={"repairs/die":"board/die","repairs/shield":"weapons/shield","repairs/mjolnir":"weapons/mjolnir","repairs/rocks_detail":"terrain/rocks","repairs/trees_detail":"terrain/trees"}
    jobs=[j for j in Path(os.environ.get("VIKING_JOBS",T/"jobs.txt")).read_text().splitlines() if j.strip()]
    # Keep the canonical 83-job file unchanged. These additional repairs have
    # their own receipts and do not invalidate historical production receipts.
    anatomy_repairs={"repairs/anatomy_dwalin":"characters/dwalin",
                     "repairs/anatomy_einheriar":"characters/einheriar",
                     "repairs/anatomy_walkirie":"characters/walkirie"}
    repairs.update(anatomy_repairs)
    if "characters/odin" in jobs:
        at=jobs.index("characters/odin")
        jobs[at:at]=[j for j in anatomy_repairs if j not in jobs]
    # One verified handoff can coexist with earlier explicitly deferred jobs.
    # Do not relax the normal dirty-worktree gate for new work.
    resume_job=None
    staged=list((W/"staging").glob("*.json")) if (W/"staging").is_dir() else []
    if len(staged)==1 and staged[0].name=="landmarks__loki_chains.json" and "landmarks/loki_chains" in jobs:
        candidate=json.loads(staged[0].read_text())
        files=candidate.get("files")
        if (candidate.get("job")=="landmarks/loki_chains" and candidate.get("base_commit")==git("rev-parse","HEAD")
                and isinstance(files,list) and files and all(isinstance(f,str) for f in files)
                and len(files)==len(set(files)) and set(files)==changed() and not git("diff","--cached","--name-only")
                and candidate.get("validation") and candidate.get("godot_test")):
            resume_job="landmarks/loki_chains"
    for job in jobs:
        if not job.strip(): continue
        key=job.replace("/","__")
        asset_job=repairs.get(job,job)
        anatomy_job=asset_job.startswith(("characters/","creatures/"))
        anatomy_repair=job in anatomy_repairs
        anatomy_glb="assets/packs/default/"+asset_job+"/"+asset_job.split("/")[-1]+".glb"
        review_path="asset_sources/"+asset_job+"/anatomy_v1/review.json"
        receipt=W/"completed"/(key+".json")
        manifest=W/"staging"/(key+".json")
        pending=W/"staging"/(key+".pending.json")
        manifest.parent.mkdir(exist_ok=True)
        if receipt.exists():
            d=json.loads(receipt.read_text())
            if d.get("job")==job and d.get("commit") and d.get("files") and all((R/f).is_file() for f in d["files"]) and subprocess.run(["git","merge-base","--is-ancestor",d["commit"],"HEAD"],cwd=R).returncode==0:
                record(job,"completed",commit=d["commit"]);continue
            record(job,"invalid_receipt");return 1
        if not pending.exists() and not manifest.exists() and (job in external_art_jobs or (deferred and (job=="animations/combat" or job.startswith("integration/"))) or job.startswith("integration/")):
            old_status=json.loads(state.read_text()).get(job,{}).get("status") if state.exists() else None
            prior_deferred=(resume_job is not None and jobs.index(job)<jobs.index(resume_job) and old_status=="deferred")
            if (changed() or git("diff","--cached","--name-only")) and not prior_deferred:
                record(job,"dirty_workspace",files=sorted(changed()));return 1
            reason=("Licensed game-art asset and verified handoff required" if job in external_art_jobs else ("Final integration requires tested R2.0 and approved A6-3D topology; separate acceptance needed" if job.startswith("integration/") else "Deferred until outstanding assets are resolved"))
            record(job,"deferred",reason=reason)
            deferred.append(job)
            continue
        if pending.exists():
            d=json.loads(pending.read_text())
            if d.get("job")!=job or git("rev-parse","HEAD")!=d.get("commit") or changed():
                record(job,"pending_conflict");return 1
        else:
            if git("diff","--cached","--name-only"):
                record(job,"staged_changes");return 1
            if not manifest.exists():
                if changed():
                    record(job,"dirty_workspace",files=sorted(changed()));return 1
                before=git("rev-parse","HEAD")
                record(job,"running")
                prompt=f"""Execute ONLY job {job}, runtime asset path {asset_job}. In rebuild mode an older runtime model alone is not evidence of completion. Inspect existing verified source artifacts and receipts first; reuse compatible materials, rigs and passing stages as specified in the cost-aware execution section of PRODUCTION.md. Repair only the defective stage when the installed workflow permits it, then run all required downstream checks. Preserve the old runtime version until the replacement passes validation. Repair jobs use the original asset paths and a separate job receipt; follow the exact correction in PRODUCTION.md, never replace an accepted model merely to increase texture resolution. Terrain detail repairs are explicitly authorized: preserve old evidence and compare the improved geometry, materials and runtime behavior before replacement. For equipment/helmet use the verified accepted archive in workspace references; do not generate again. Effects, rigs and animations require their actual engine/Blender deliverables, not a static placeholder. Mjolnir remains explicitly included in rebuild mode; preserve its original source. Never skip mandatory checks, hooks or approvals. Keep one worker and one expensive operation at a time; do not enable optional 512 control previews without explicit workflow support and recorded approval. Using {T/'PRODUCTION.md'} and {T/'quality-budget.json'}. Follow the latest Unattended production continuation section: for rocks use the existing exact candidate and saved four-mode host evidence, not regeneration; for later independent art, document pending hardware acceptance when no physical GPU is available, while retaining all mandatory non-hardware checks and final release gates. The newest Final override section controls: rocks actual captured sizes differ from the requested sizes; this is explicitly a pending RELEASE test, not a reason to block the art handoff. First read the existing job.mQymaqJj evidence review and verify the exact saved evidence; reuse passed stages, do not repeat imports, geometry generation or host benchmarks for unchanged bytes. Record measured actual sizes and pending exact-resolution validation. Publish only after all other applicable checks pass and proceed normally.
Repository {R}; workspace {W}; Procedura {P}. Inspect workflow first. Resume only this job; an aborted run requires a fresh unique run name. Use explicit text-only mode unless a reference PNG exists. Use existing textures. Follow all hooks and approvals. Generate, validate and integrate actual assets. Test Godot if available, otherwise report pending. Do not stage, commit, push or modify .git; the outer supervisor handles publication. Do not modify the production manager or unrelated files. After successful preparation write a handoff manifest {manifest} with keys job, base_commit (must equal {before}), files (all changed repository-relative deliverables), validation, godot_test. This is not a Procedura receipt or a completion receipt. Do not write it for unfinished work. Stop after this job."""
                if anatomy_job:
                    prompt += f"""
MANDATORY newest Character anatomy standard (PRODUCTION.md and character-anatomy.md).
Read it in full. Apply it to actual editable geometry, not an illustration, scene
offset, or a head-scale trick. For humanoid characters fix the neck-to-skull and
neck-to-shoulder contour; shorten/lower only as anatomy warrants. For other creatures
adapt the standard to their species. All new characters and creatures need a
documented anatomy assessment before handoff.
The user's latest explicit authorization permits these independent Blender-derived repairs of accepted or sealed source copies; this is not resuming or editing a frozen Procedura run. The older fresh-run policy still applies to unfinished Procedura runs.
For the three anatomy repair jobs, reuse the published blend/source and material maps.
The runtime target is {anatomy_glb}. Preserve old runtime/source in Git history,
never edit sealed artifacts or historic receipts. Do not remove prior files.
For Odin, inspect the existing sealed 20-part candidate at
{P/'outputs/mcp/odin_rebuild_bzad3afm'} and official finish receipt first.
If verified, repair a derived editable copy, giving the silver beard a readable
three-strand braid and preserving its bronze tie and accepted separate helmet.
Do not start a new full run merely for the beard or neck. Do not change the pinned
Procedura engine; if the installed protocol disallows a derived repair, stop and
report. Close any interrupted non-final prior run through the official abort
command only when no worker is active and its identity is verified.
Produce actual matched before/after renders (front, profile, three-quarter,
close game/FPP and LODs as applicable), animation checks and GLB reimport plus
isolated Godot import/runtime checks. Refit rest bones and sockets, preserve
skin weights and motion, verify no seams or clipping. Record source and candidate
hashes, measured anatomy changes and limitations. Publish only after all applicable
checks pass. Required review file {review_path}: JSON with
status="passed", geometry_sha256 (actual final runtime GLB SHA-256),
visual_review="passed", rig_check="passed", godot_check="passed",
and evidence (list of repo-relative nonempty PNG paths under
asset_sources/{asset_job}/anatomy_v1/; at least front, side and three-quarter).
For repair jobs also record baseline_sha256 (original GLB SHA-256 at base HEAD)
and matched before views, and include the actual modified GLB in the handoff.
Use runtime mesh path from the existing registry for creatures if different;
record runtime_glb in review.json. All review/evidence files must be part of the
handoff. Never fabricate a pass. If any required check fails, stop with no handoff.
"""
                log=W/"logs"/(key+".log")
                with log.open("a") as out:
                    proc=subprocess.Popen(["codex","exec","--add-dir",str(R),"--add-dir",str(W),prompt],cwd=P,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
                    for line in proc.stdout:
                        print(line,end="",flush=True);out.write(line);out.flush()
                    code=proc.wait()
                if code or not manifest.exists():
                    record(job,"blocked",exit_code=code,log=str(log));return 1
            d=json.loads(manifest.read_text())
            files=d.get("files")
            if d.get("job")!=job or d.get("base_commit")!=git("rev-parse","HEAD") or not isinstance(files,list) or not files or not all(isinstance(f,str) for f in files) or not d.get("validation") or not d.get("godot_test") or set(files)!=changed() or git("diff","--cached","--name-only"):
                record(job,"invalid_manifest");return 1
            if anatomy_job:
                try:
                    assert not sys.flags.optimize, "Anatomy evidence checks require Python without -O"
                    review=json.loads((R/review_path).read_text())
                    assert review_path in files
                    assert all(review[k]=="passed" for k in ("status","visual_review","rig_check","godot_check"))
                    runtime=review.get("runtime_glb",anatomy_glb)
                    assert isinstance(runtime,str) and runtime.startswith("assets/packs/default/"+asset_job+"/") and runtime.endswith(".glb")
                    assert not Path(runtime).is_absolute() and ".." not in Path(runtime).parts
                    assert runtime in files and (R/runtime).is_file()
                    assert review["geometry_sha256"]==hashlib.sha256((R/runtime).read_bytes()).hexdigest()
                    evidence=review["evidence"]
                    assert isinstance(evidence,list) and len(set(evidence))>=3
                    for image in evidence:
                        assert isinstance(image,str) and image.startswith("asset_sources/"+asset_job+"/anatomy_v1/") and image.endswith(".png")
                        assert ".." not in Path(image).parts and image in files
                        assert (R/image).is_file() and (R/image).stat().st_size>8
                        with (R/image).open("rb") as png:
                            assert png.read(8)==bytes.fromhex("89504e470d0a1a0a")
                    if anatomy_repair:
                        assert runtime==anatomy_glb
                        old=subprocess.check_output(["git","show","HEAD:"+runtime],cwd=R)
                        assert review["baseline_sha256"]==hashlib.sha256(old).hexdigest()
                        assert review["baseline_sha256"]!=review["geometry_sha256"]
                        assert len(set(evidence))>=6
                except (AssertionError, KeyError, TypeError, ValueError, OSError, subprocess.CalledProcessError) as error:
                    record(job,"anatomy_evidence_failed",error=str(error));return 1
            for f in files:
                rel=Path(f)
                path=R/rel
                allowed=f.startswith("assets/packs/default/"+asset_job+"/") or f.startswith("asset_sources/"+asset_job+"/") or f.startswith("scripts/") or f.startswith("tests/") or (anatomy_job and f.startswith("assets/packs/default/characters/") and f.endswith(".tscn"))
                # Only this exact companion script is permitted for the chains integration.
                allowed=allowed or (job=="landmarks/loki_chains" and f=="assets/packs/default/landmarks/loki_prison/loki_prison.gd")
                if not allowed or rel.is_absolute() or ".." in rel.parts or not path.resolve().is_relative_to(R.resolve()) or path.is_symlink() or not path.is_file() or path.stat().st_size>=100_000_000:
                    record(job,"unsafe_or_large_file",file=f);return 1
                if path.suffix.lower()==".glb":run([sys.executable,str(T/"validate-assets.py"),str(path)])
            if not any(not f.endswith(("README.md",".gitkeep")) for f in files):
                record(job,"no_deliverables");return 1
            run(["git","--literal-pathspecs","add","--",*files])
            run(["git","commit","-m","Produce "+job])
            d["commit"]=git("rev-parse","HEAD")
            save_json(pending,d)
        try:
            run(["git","push","origin","HEAD"])
        except subprocess.CalledProcessError:
            record(job,"push_pending",commit=d["commit"]);return 1
        save_json(receipt,d)
        pending.unlink()
        manifest.unlink(missing_ok=True)
        record(job,"completed",commit=d["commit"])
    if deferred:
        print("Production incomplete; deferred jobs: "+", ".join(deferred),flush=True)
        return 2
    return 0
if __name__=="__main__":sys.exit(main())

#!/usr/bin/env python3
"""Sequential production supervisor. Never bypass Codex approvals."""
import os, json, subprocess, sys, time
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
    d[job]={"status":status,"time":time.time(),**extra}
    tmp=state.with_suffix(".tmp");tmp.write_text(json.dumps(d,indent=2));tmp.replace(state)
def git(*args):
    return subprocess.check_output(["git",*args],cwd=R,text=True).strip()
def main():
    for job in (T/"jobs.txt").read_text().splitlines():
        if not job.strip(): continue
        receipt=W/"completed"/(job.replace("/","__")+".json")
        if receipt.exists():
            d=json.loads(receipt.read_text())
            if d.get("job")==job and d.get("commit") and all((R/f).is_file() for f in d.get("files",[])) and d.get("files"):
                if subprocess.run(["git","merge-base","--is-ancestor",d["commit"],"HEAD"],cwd=R).returncode==0:
                    record(job,"completed",commit=d["commit"]);continue
        before=git("rev-parse","HEAD")
        record(job,"running")
        prompt=f"""Execute ONLY job {job} from {T/'jobs.txt'} using {T/'PRODUCTION.md'}.
Repository {R}; workspace {W}; Procedura {P}. Inspect active workflow first. Resume only if it belongs to this job; otherwise stop and report. For new geometry use explicit text-only mode unless a reference PNG already exists. Use existing PNG textures in {W/'textures'}. Do not bypass hooks or approvals. Validate outputs, integrate in actual game code, test Godot when available, commit only job files and push. If any required step fails stop without receipt. After successful push write JSON receipt {receipt} with keys job, commit (full SHA), files (nonempty repository-relative list of actual deliverables, not README), validation, godot_test. Do not write receipt for unfinished work. Stop after this job."""
        log=W/"logs"/(job.replace("/","__")+".log")
        with log.open("a") as out:
            proc=subprocess.Popen(["codex","exec","--add-dir",str(R),"--add-dir",str(W),prompt],cwd=P,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
            for line in proc.stdout:
                print(line,end="",flush=True);out.write(line);out.flush()
            code=proc.wait()
        if code or not receipt.exists():
            record(job,"blocked",exit_code=code,log=str(log));return 1
        d=json.loads(receipt.read_text())
        after=git("rev-parse","HEAD")
        if d.get("job")!=job or d.get("commit")!=after or before==after or not d.get("files"):
            record(job,"invalid_receipt");return 1
        for f in d["files"]:
            path=(R/f).resolve()
            if not path.is_relative_to(R.resolve()) or not path.is_file():
                record(job,"missing_file",file=f);return 1
            if path.suffix.lower()==".glb":run([sys.executable,str(T/"validate-assets.py"),str(path)])
            run(["git","ls-files","--error-unmatch",f],stdout=subprocess.DEVNULL)
        run(["git","push","origin","HEAD"])
        record(job,"completed",commit=after)
    return 0
if __name__=="__main__":sys.exit(main())

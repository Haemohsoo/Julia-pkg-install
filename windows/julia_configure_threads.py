import json, os, pathlib, shutil, subprocess, sys, datetime
from jupyter_client.kernelspec import KernelSpecManager
exe, depot, python_dir, nt, ni, ng, verify, log = sys.argv[1:]
def emit(s):
    print(s, flush=True)
    with open(log, 'a', encoding='utf-8') as f: f.write(str(s)+'\n')
def main():
    root = (pathlib.Path(python_dir)/'share/jupyter/kernels').resolve()
    matches=[]
    for name, info in KernelSpecManager().get_all_specs().items():
        p=pathlib.Path(info['resource_dir']).resolve()
        if name.startswith('winpy-julia-') and p.parent == root:
            spec=json.loads((p/'kernel.json').read_text(encoding='utf-8-sig'))
            if spec.get('language')=='julia' and os.path.normcase(os.path.abspath(spec['argv'][0]))==os.path.normcase(os.path.abspath(exe)):
                matches.append((name,p/'kernel.json',spec))
    if len(matches)!=1: raise RuntimeError(f'Expected one matching managed kernel, found {len(matches)}')
    name,path,spec=matches[0]
    original=path.read_bytes()
    argv=spec['argv']; new=[argv[0]]; i=1
    while i<len(argv):
        a=argv[i]
        if a in ('-e','--eval','-E','--print','--') or not a.startswith('-'):
            new.extend(argv[i:]); break
        if a in ('--threads','-t','--gcthreads'):
            i+=2; continue
        if a.startswith(('--threads=','--gcthreads=')) or (a.startswith('-t') and len(a)>2):
            i+=1; continue
        new.append(a); i+=1
    flags=[f'--threads={nt},{ni}',f'--gcthreads={ng},0']
    new[1:1]=flags
    spec['argv']=new
    emit(f'[PLAN] {path}\n{flags}')
    if input('Apply changes? [y/N]: ').strip().lower()!='y': emit('[CANCELLED]'); return
    env=os.environ.copy(); env.update(spec.get('env',{}))
    project=env.get('JULIA_PROJECT')
    if not project or not pathlib.Path(project,'Project.toml').is_file(): raise RuntimeError('Managed project missing')
    if os.path.normcase(env.get('JULIA_DEPOT_PATH',''))!=os.path.normcase(depot): raise RuntimeError('Managed depot differs from selected depot')
    result=subprocess.run([exe,*flags,'--startup-file=yes',f'--project={project}',verify,nt,ni,ng],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,encoding='utf-8',errors='replace')
    emit(result.stdout)
    if result.returncode: raise RuntimeError('Runtime verification failed; no changes applied')
    if path.read_bytes()!=original: raise RuntimeError('Kernel changed during verification')
    stamp=datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    backup=path.with_name('kernel.json.backup-'+stamp); shutil.copy2(path,backup)
    tmp=path.with_name('kernel.json.tmp-'+stamp)
    try:
        tmp.write_text(json.dumps(spec,indent=4)+'\n',encoding='utf-8'); os.replace(tmp,path)
        assert json.loads(path.read_text(encoding='utf-8'))==spec
    except BaseException:
        shutil.copy2(backup,path); raise
    finally:
        tmp.unlink(missing_ok=True)
    emit(f'[BACKUP] {backup}\n[PASS] Managed kernel updated. Restart kernel.')
try:
    main(); emit('Exit code: 0')
except Exception as e:
    emit(f'[FAIL] {e}\nExit code: 1'); sys.exit(1)

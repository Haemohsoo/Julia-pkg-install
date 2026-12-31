import datetime, json, os, pathlib, re, sys
exe, depot, *roots = sys.argv[1:]
python = os.environ['JULIA_PYTHONCALL_EXE']
config = pathlib.Path(depot)/'config'
startup = config/'startup.jl'
selection = config/'external-python.txt'
start, end = '# BEGIN JULIA EXTERNAL PYTHON', '# END JULIA EXTERNAL PYTHON'
old = startup.read_text(encoding='utf-8-sig') if startup.exists() else ''
if old.count(start) != old.count(end) or old.count(start)>1: raise RuntimeError('Malformed startup block')
# Julia string escaping: JSON escapes backslashes and quotes; escape interpolation too.
quoted = json.dumps(python, ensure_ascii=False).replace('$', r'\$')
block = f'{start}\nENV["JULIA_CONDAPKG_BACKEND"] = "Null"\nENV["JULIA_PYTHONCALL_EXE"] = {quoted}\nENV["PYTHONNOUSERSITE"] = "1"\n{end}'
new = re.sub(re.escape(start)+r'.*?'+re.escape(end),lambda _:block,old,flags=re.S) if start in old else old.rstrip()+'\n\n'+block+'\n'
updates = {startup:new.encode(),selection:(python+'\n').encode()}
def norm(p): return os.path.normcase(os.path.abspath(p))
for root in roots:
    for path in (pathlib.Path(root)/'share/jupyter/kernels').glob('*/kernel.json'):
        spec=json.loads(path.read_text(encoding='utf-8-sig'))
        if spec.get('language','').lower()!='julia' or not spec.get('argv') or norm(spec['argv'][0])!=norm(exe): continue
        env=spec.setdefault('env',{})
        if norm(env.get('JULIA_DEPOT_PATH',''))!=norm(depot): continue
        env.update(JULIA_CONDAPKG_BACKEND='Null',JULIA_PYTHONCALL_EXE=python,PYTHONNOUSERSITE='1')
        updates[path]=(json.dumps(spec,indent=4,ensure_ascii=False)+'\n').encode()
for path in updates: print('[PLAN]',path)
if input('Persist verified configuration? [y/N]: ').strip().lower()!='y': sys.exit(0)
stamp=datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f')
originals={p:p.read_bytes() if p.exists() else None for p in updates}
def write(p,data):
    p.parent.mkdir(parents=True,exist_ok=True)
    tmp=p.with_name(p.name+'.tmp-'+stamp)
    try: tmp.write_bytes(data); os.replace(tmp,p)
    finally: tmp.unlink(missing_ok=True)
try:
    for p,data in originals.items():
        if data is not None: write(p.with_name(p.name+'.backup-'+stamp),data)
    for p,data in updates.items():
        if (p.read_bytes() if p.exists() else None)!=originals[p]: raise RuntimeError(f'Concurrent change: {p}')
    applied=[]
    for p,data in updates.items(): write(p,data); applied.append(p)
except BaseException:
    for p in locals().get('applied',[]):
        if originals[p] is None: p.unlink(missing_ok=True)
        else: write(p,originals[p])
    raise
print('[PASS] Restart Julia and Jupyter. Existing Conda files retained.')

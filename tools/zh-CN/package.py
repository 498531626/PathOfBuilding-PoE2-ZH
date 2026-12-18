"""Build from a verified official portable ZIP, never a developer directory."""
import argparse, hashlib, json, re, subprocess, os, tempfile, shutil
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

HERE = Path(__file__).resolve().parent
SRC = HERE.parents[1]/'src'
def digest(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream,'sha256').hexdigest()

def compile_updater(folder,tag):
    compiler=Path(os.environ['WINDIR'])/'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
    args=[compiler,'/nologo','/codepage:65001','/r:System.IO.Compression.dll',
          '/r:System.IO.Compression.FileSystem.dll','/r:System.Windows.Forms.dll']
    test=folder/'updater-tests.exe'
    subprocess.run(args+['/main:Checks','/out:'+str(test),HERE/'Updater.cs',HERE/'updater-test.cs'],check=True)
    subprocess.run([test],check=True)
    full=folder/'upgrade-tests.exe'
    subprocess.run(args+['/main:UpgradeTest','/out:'+str(full),HERE/'Updater.cs',HERE/'upgrade-test.cs'],check=True)
    updater=folder/f'Update-{tag}.exe'
    subprocess.run(args+['/target:winexe','/out:'+str(updater),HERE/'Updater.cs'],check=True)
    return updater

def package(source,output,previous=None):
    baseline=json.loads((HERE/'baseline.json').read_text())
    if digest(source)!=baseline['digest']: raise ValueError('Official ZIP mismatch')
    tag=re.search(r'version = "(v[\d.]+-zh\.\d+)"',(SRC/'Modules/ChineseUpdate.lua').read_text('utf8'))[1]
    if not tag.startswith(baseline['version']+'-zh.'): raise ValueError('Unexpected upstream version')
    overlay=set((HERE/'overlay.txt').read_text().splitlines())
    output.mkdir(parents=True,exist_ok=True)
    target=output/f'PoB2-zh-CN-{tag}.zip'
    with tempfile.TemporaryDirectory(dir=output) as temp:
        updater=compile_updater(Path(temp),tag)
        staged=Path(temp)/target.name
        with ZipFile(source) as en, ZipFile(staged,'w',ZIP_DEFLATED,compresslevel=2) as zh:
            for name in en.namelist():
                if name not in overlay and not name.endswith('/'):
                    with en.open(name) as old, zh.open(name,'w') as new:
                        shutil.copyfileobj(old,new)
            for name in sorted(overlay):
                if not re.fullmatch(r'(?:Launch\.lua|(?:Modules|Classes|Localization)/[\w-]+\.(?:lua|png|txt))',name):
                    raise ValueError(name)
                zh.write(SRC/name,name)
            zh.write(updater,updater.name)
        with ZipFile(staged) as z:
            if z.testzip() or b'probe.log' in z.read('Launch.lua'): raise ValueError('Invalid portable ZIP')
            for name in overlay:
                if z.read(name)!=(SRC/name).read_bytes(): raise ValueError(name)
        command=[Path(temp)/"upgrade-tests.exe",staged]
        if previous:
            command.append(previous)
        subprocess.run(command,check=True)
        staged.replace(target)
    checksum=digest(target)
    target.with_suffix('.zip.sha256').write_text(f'{checksum}  {target.name}\n',encoding='ascii')
    print(target,checksum)

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('source',type=Path)
    parser.add_argument('output',type=Path)
    parser.add_argument('--previous',type=Path,help='Verified previous portable ZIP for the isolated upgrade test')
    args=parser.parse_args()
    package(args.source,args.output,args.previous)

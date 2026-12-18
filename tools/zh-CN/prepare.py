"""Prepare a candidate in a disposable Actions checkout only. No publication operations."""
import json, os, re, shutil, subprocess, sys
from pathlib import Path
from urllib.request import Request, urlopen
from package import digest, HERE, SRC, package

UPSTREAM = 'PathOfBuildingCommunity/PathOfBuilding-PoE2'
ASSET='PathOfBuildingCommunity-PoE2-Portable.zip'
BASE=HERE/'baseline.json'
def get_release():
    req=Request('https://api.github.com/repos/'+UPSTREAM+'/releases/latest',headers={'User-Agent':'PoB2-localization-check'})
    with urlopen(req,timeout=30) as response: return json.load(response)

def plan(release, baseline):
    tag=release['tag_name']
    if release['draft'] or release['prerelease'] or not release['published_at']:
        raise ValueError('Not a published stable version')
    if not re.fullmatch(r'v\d+\.\d+\.\d+',tag): raise ValueError('New upstream tag format')
    if tuple(map(int,tag[1:].split('.'))) <= tuple(map(int,baseline['version'][1:].split('.'))): return
    asset=next(a for a in release['assets'] if a['name']==ASSET)
    sha=asset['digest']
    if not re.fullmatch('sha256:[0-9a-f]{64}',sha): raise ValueError('No SHA-256 digest')
    return tag,sha[7:]

def run(*args):
    subprocess.run(args,check=True)

def git(*args):
    return subprocess.check_output(['git',*args],text=True).strip()

def prepare(info,tmp,runner=run):
    tag,sha=info
    review=tmp/'review'
    review.mkdir()
    branch='candidate/'+tag+'-zh.1'
    original=git('rev-parse','HEAD')
    runner('git','switch','-c',branch)
    runner('git','fetch','--no-tags','https://github.com/'+UPSTREAM+'.git','refs/tags/'+tag)
    upstream=git('rev-parse','FETCH_HEAD^{commit}')
    runner('git','merge','--no-commit','--no-ff',upstream)
    # Never take an unreviewed replacement workflow or release tool from upstream.
    if git('diff','--name-only',original,'--','.github/workflows','tools/zh-CN'):
        raise RuntimeError('Review workflow/tool changes before synchronization')
    base={'version':tag,'commit':upstream,'digest':sha}
    BASE.write_text(json.dumps(base,indent=2)+'\n',encoding='utf8')
    update=SRC/'Modules/ChineseUpdate.lua'
    s,n=re.subn(r'version = "v[\d.]+-zh\.\d+"','version = "'+tag+'-zh.1"',update.read_text('utf8'))
    if n!=1: raise ValueError('Review local version marker')
    update.write_text(s,encoding='utf8')
    old=json.loads((SRC.parent/'docs/zh-CN/source-index.json').read_text('utf8'))
    for tool in ('catalog.py','gems.py'): runner(sys.executable,HERE/tool,tmp/'db')
    en=tmp/'official.zip'
    runner('curl.exe','-fsSL','--retry','2','-o',en,'https://github.com/'+UPSTREAM+'/releases/download/'+tag+'/'+ASSET)
    if digest(en)!=sha: raise ValueError('Invalid upstream archive')
    package(en,review)
    zh=next(review.glob('*.zip'))
    tests=tmp/'tests'
    runner('pwsh','-NoProfile','-File',HERE/'verify.ps1','-EnglishZip',en,'-ChineseZip',zh,'-Results',tests)
    audit=tests/'audit'
    report=json.loads((audit/'report.json').read_text('utf8'))
    if report['problems'] or report['changes'].get('regression'):
        raise ValueError('Incomplete localization audit or translation regression')
    shutil.copytree(audit,review/'audit')
    for p in ('source-index.json','gems-pending.json','pending.json'):
        (review/p).write_bytes((SRC.parent/'docs/zh-CN'/p).read_bytes())
    current=json.loads((review/'source-index.json').read_text('utf8'))
    lines=['# '+tag+' 简体中文候选包','', '仅供审核，未经所有者确认不能发布。','',
           '上游提交 '+upstream,'','双向存档及分享码样例的数值差异为 0。未知测试词缀 1 条，未计入。','',
           '还需复核新增词条、真实输入法、界面显示、在线升级与分发条件。','',
           'SHA-256 '+digest(zh),'','|类别|原匹配数|本次匹配数|本次总数|','|---|---:|---:|---:|']
    for key,item in current['counts'].items():
        lines.append('|{}|{}|{}|{}|'.format(key,old['counts'].get(key,{}).get('matched',0),item['matched'],item['total']))
    lines.extend(['','## 汉化验收','',report['verdict']+'。请复核构建产物中的 audit/index.html 与截图。', '',
                  (audit/'summary.md').read_text('utf8').replace('# 汉化验收报告','')])
    (review/'review.md').write_text('\n'.join(lines)+'\n',encoding='utf8')
    (review/'changes.txt').write_text(git('diff','--stat',original)+'\n'+git('diff',original,'--','src/Localization/*.lua'),encoding='utf8')
    runner('git','add','--','tools/zh-CN/baseline.json','src/Modules/ChineseUpdate.lua','src/Localization','docs/zh-CN')
    runner('git','commit','-m','Prepare Chinese candidate '+tag)
    runner('git','bundle','create',review/'candidate.bundle',branch,'^'+original,'^'+upstream)
    with open(os.environ['GITHUB_OUTPUT'],'a',encoding='utf8') as f:
        print('version='+tag,file=f)
        print('archive='+digest(zh),file=f)

def main():
    info=plan(get_release(),json.loads(BASE.read_text()))
    if not info:
        print("No newer stable version. Skipping package and draft.")
        return
    print('New version',info[0])
    if '--prepare' in sys.argv:
        if os.environ.get('GITHUB_ACTIONS')!='true' or os.environ.get('GITHUB_REPOSITORY')!='498531626/PathOfBuilding-PoE2-ZH':
            raise RuntimeError('Use the disposable fork runner')
        if git('ls-remote','--heads','origin','refs/heads/candidate/'+info[0]+'-zh.1'):
            print('Candidate already exists. Skipping duplicate build.')
            return
        prepare(info,Path(os.environ['RUNNER_TEMP']))

if __name__=='__main__': main()

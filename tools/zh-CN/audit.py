"""Inspect Lua UI sources and the isolated client's actual display output. No external services."""
import argparse
from collections import Counter, defaultdict
from pathlib import Path
import hashlib
import json
import re
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
DOC = ROOT/'docs/zh-CN'
SCREENS = 'LIST IMPORT NOTES CONFIG TREE SKILLS ITEMS CALCS PARTY COMPARE SAVE_AS LOADOUTS SKILL_SETS ITEM_SETS CONFIG_SETS SPECTRES BEASTS OPTIONS HELP'.split()
GROUPS = 'TREE GEMS UNIQUE RARE BASE EFFECTS CONFIG MONSTERS SOURCE'.split()
# Only literal parameters known to be display copy. Never execute strings from the source tree.
CALLS = {
    'ButtonControl':{3}, 'CheckBoxControl':{3,5}, 'LabelControl':{3}, 'EditControl':{4},
    'ResizableEditControl':{4}, 'DropDownControl':{3,5}, 'DraggerControl':{3},
    'OpenPopup':{3}, 'OpenMessagePopup':{1,2}, 'OpenConfirmPopup':{1,2,3,5},
    'OpenNoteEditPopup':{1}, 'AddLine':{2}, 'DrawString':{6}, 'SetPlaceholder':{1},
    'ShowErrMsg':{1}, 'ShowPrompt':{4}, 'SetTooltip':{1}, 'AddStatComparesToTooltip':{4},
}
FIELDS = set('tooltip tooltipText title label prompt helpText placeholder message section header warning desc description'.split())
TOKEN = re.compile(
    r'(?P<comment>--\[(?P<ce>=*)\[.*?\](?P=ce)\]|--[^\n]*)|'
    r'(?P<long>\[(?P<eq>=*)\[(?P<body>.*?)\](?P=eq)\])|'
    r'''(?P<string>"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')|'''
    r'(?P<name>[a-zA-Z_]\w*)|(?P<other>\.\.|==|~=|\S)', re.S)
COLOR = re.compile(r'\^x[\da-fA-F]{6}|\^\d')
LETTERS = re.compile('[a-zA-Z]{2}')
FORMAT = re.compile(r'%[-+ #0]*\d*(?:\.\d+)?[cdiouxXeEfgGqs%]')
def literals(source):
    """Use Lua tokens, including long comments/strings, to keep argument and line numbers."""
    stack,prev,prev2=[], '', ''
    line,end=1,0
    for m in TOKEN.finditer(source):
        line+=source.count('\n',end,m.start())
        start=line
        line+=m[0].count('\n')
        end=m.end()
        if m['comment']: continue
        t=m[0]
        if m['string'] or m['long']:
            value=m['body'] if m['long'] else re.sub(r'''\\([nrt"'\\])''',
                lambda x:{'n':'\n','r':'\r','t':'\t'}.get(x[1],x[1]),t[1:-1])
            value=value.strip()
            if LETTERS.search(COLOR.sub('',value)) and len(value)<4096:
                direct=prev=='=' and prev2 in FIELDS
                for bracket,name,n in reversed(stack):
                    if bracket=='{' and name=='': continue
                    if name in ('format','s_format','WrapString','StripEscapes') and n==1: continue
                    direct |= n in CALLS.get(name,())
                    break
                fragment=prev=='..' or source[end:end+30].lstrip().startswith('..') or FORMAT.search(value)
                # Multiword strings with no known sink are leads, not confirmed UI omissions.
                fallback=re.search(r'[A-Za-z]{2,}[ ,:]+[A-Za-z]{2}',value) and not re.search(r'[{}<>\\]|https?://',value)
                if direct or fallback:
                    yield ('fragment' if fragment else 'source') if direct else 'candidate',start,value
            t='<literal>'
        elif t in ('(','[','{'):
            stack.append([t,prev if t=='(' else '',1])
        elif t in (')',']','}'):
            if stack: stack.pop()
        elif t==',' and stack:
            stack[-1][2]+=1
        prev2,prev=prev,t

def collect(base):
    src=ROOT/'src'
    files=sorted([*src.glob('*.lua'),*(src/'Classes').rglob('*.lua'),*(src/'Modules').rglob('*.lua')])
    counts={}
    with (base/'zh/audit-input.jsonl').open('w',encoding='utf8',newline='\n') as f:
        for path in files:
            file=path.relative_to(ROOT).as_posix()
            rows=list(literals(path.read_text('utf-8-sig')))
            counts[file]=len(rows)
            for kind,line,text in rows:
                f.write(json.dumps([kind,path.stem,file+':'+str(line),text],ensure_ascii=False)+'\n')
    (base/'audit/inventory.json').write_text(json.dumps(counts,indent=2),encoding='utf8')
    print('Lua files:',len(counts),'candidate literals:',sum(counts.values()))

# The exclusions cover technical tokens only, never discard a whole mixed-language row.
SAFE = re.compile(r'(?<![A-Za-z])(?:Ctrl|Alt|Shift|Esc|Tab|Space|Enter|Backspace|Delete|Home|End|'
                  r'F\d{1,2}|Path of Building|PoB2?|PoE2?|GitHub|HTTP(?:S)?|URL|XML|JSON|UTF-8|'
                  r'IPv[46]|Maxroll|pobb\.in|pob\.codes|poe\.ninja|Settings\.xml|Builds|\.build|'
                  r'v\d+\.\d+\.\d+-zh\.\d+)(?![A-Za-z])')
MISSING = re.compile('译名待核|待翻译|译名未核实|（待核）')
GEOMETRY = {'overlap','overflow','bounds'}
STATIC = {'source','fragment','candidate'}
CODES = re.compile(r'[\uFFFD\ud800-\udfff]|Ã.|â€|锟斤拷|[\x00-\x08\x0b-\x1f]')
NUM = re.compile(r'\d+(?:\.\d+)?')
def normalize(s):
    return ' '.join(NUM.sub('#',s).split())

def classify(kind,text,page=""):
    if CODES.search(text): return 'encoding'
    if kind in GEOMETRY: return kind
    if not LETTERS.search(text): return ''
    if MISSING.search(text): return 'pending'
    residual=SAFE.sub('',text)
    if not LETTERS.search(residual) or text in ('Sample','Example'): return 'technical'
    if kind=='candidate' and (page in ('ModParser','_SimpleGraphic.def') or re.match(
            r'^(?:Condition|Multiplier|EnemyCondition|SkillType):\w|^(?:VAR BOLD|FONTIN SC|FONTIN ITALIC)$',text)):
        return 'internal'
    if kind in STATIC: return kind
    if kind in ('effect','modifier','base','variant'): return 'data'
    return 'english'

def signature(*items):
    return hashlib.sha256(json.dumps(items,ensure_ascii=False).encode()).hexdigest()[:20]

def classify_events(events):
    counts,errors,shots,issues,controls={},[],[],{},Counter()
    translated=set()
    seen=set()
    locations=defaultdict(set)
    totals=Counter()
    finished=False
    for r in events:
        if finished: raise ValueError('Extra records after completion marker')
        if r[0]=='done': finished=True
        elif r[0]=='fatal': raise ValueError('Audit failed: '+str(r[1:])[:300])
        elif r[0]=='screen': shots.append(r[1:])
        elif r[0]=='error': errors.append(r[1:])
        elif r[0]=='control': controls[r[1]]+=1
        elif r[0]=='count': counts[r[1]]=r[2:]
        elif r[0]=='text':
            _,kind,page,key,source,result,detail=r
            totals[kind]+=1
            if kind in STATIC:
                locations[source].add(key)
            status=classify(kind,result,page)
            # Use a stable source fingerprint. Line numbers, numeric rolls and coordinates
            # change under upstream edits and should not turn existing issues into new ones.
            origin=signature(kind,page,normalize(source))
            if not status:
                if source!=result and LETTERS.search(source): translated.add(origin)
                continue
            fingerprint=signature(origin,status,normalize(result))
            if fingerprint not in issues:
                issues[fingerprint]=dict(status=status,kind=kind,page=page,key=key,source=source,
                   result=result,detail=detail,count=0,examples=[],origin=origin,code=fingerprint)
            row=issues[fingerprint]
            row['count']+=1
            if len(row['examples'])<4 and key not in row['examples']: row['examples'].append(key)
            if kind not in GEOMETRY: seen.add(origin)
        else: raise ValueError('Unknown event '+str(r[0]))
    if not finished: raise ValueError('Audit incomplete. No final marker')
    for row in issues.values():
        row['links']=sorted(locations.get(row['source'],()))[:5]
    return dict(counts=counts,screens=shots,errors=errors,controls=dict(controls),totals=dict(totals),
                issues=list(issues.values()),translated=sorted(translated-seen))

def validate(data,inventory,nshots):
    problems=[]
    if [s[0] for s in data['screens']]!=SCREENS or nshots!=len(SCREENS):
        problems.append('截图数量或顺序不符')
    for name in GROUPS:
        total,fail=data['counts'].get(name,(0,0))
        if not total or fail: problems.append(f'{name} 总数 {total}，失败 {fail}')
    if data['errors']: problems.append('存在执行异常')
    if data['counts'].get('SOURCE',[0])[0]!=sum(inventory.values()): problems.append('源码清单未完整处理')
    if not data['controls'] or any(not data['totals'].get(k) for k in ('draw','option','tooltip','source')):
        problems.append('缺少运行时证据')
    return problems

def compare(data,baseline):
    ids=set(baseline.get('issues',()))
    translated=set(baseline.get('translated',()))
    known=set(baseline.get('known',()))
    for row in data['issues']:
        row['change']='existing' if row['code'] in ids else ('new' if baseline else 'initial')
        if row['change']=='new' and row['origin'] in known: row['change']='changed'
        if row['origin'] in translated and row['status'] not in GEOMETRY|{'technical'}:
            row['change']='regression'
    return len(ids-{x['code'] for x in data['issues']})

def summary(data):
    lines=['# 汉化验收报告','',f"版本 {data['version']}。{data['verdict']}。",'',
           f"已扫描 {data['files']} 个 Lua 文件，记录 {len(data['screens'])} 个页面或弹窗，检查 {sum(data['controls'].values())} 次控件显示。",'',
           '同一类别、页面、原文和显示结果按数字模板归组。条数指待核模板，不能换算成翻译完成百分比。','',
           '| 类型 | 模板数 | 出现次数 |','|---|---:|---:|']
    for key,zh in STATUS.items():
        rows=[r for r in data['issues'] if r['status']==key]
        lines.append(f'| {zh} | {len(rows)} | {sum(r["count"] for r in rows)} |')
    lines+=['','| 数据集 | 遍历数 | 失败 |','|---|---:|---:|']
    for name,(n,err) in data['counts'].items(): lines.append(f'| {name} | {n} | {err} |')
    lines+=['',f"疑似退化 {data['changes'].get('regression',0)} 组，新增 {data['changes'].get('new',0)} 组，文字有变 {data['changes'].get('changed',0)} 组，旧记录未复现 {data['absent']} 组。",
            '','未复现可能来自样例、数据或界面变化，需复核。源码候选、原始数据和布局风险不等同于玩家已看见的漏译。',
            '','打开同目录的 index.html 可搜索原文、显示结果和定位信息，查看截图。']
    return '\n'.join(lines)+'\n'

STATUS={'english':'界面或提示含英文','pending':'已标待核','encoding':'疑似乱码','overflow':'可能截断',
        'overlap':'可能重叠','bounds':'可能越界','source':'界面源码字面量','fragment':'动态文案片段',
        'candidate':'其他源码线索','data':'数据原文待核','technical':'快捷键及技术标识','internal':'内部解析或调试线索'}
def report(base,strict=False,baseline_path=None):
    folder=base/'audit'
    inventory=json.loads((folder/'inventory.json').read_text('utf8'))
    with (base/'zh/audit-events.jsonl').open(encoding='utf8',errors='replace') as stream:
        data=classify_events(map(json.loads,stream))
    images=sorted((folder/'screens').glob('*.jpg'), key=lambda p:(p.stat().st_mtime_ns,p.name))
    problems=validate(data,inventory,len(images))
    if len(images)==len(SCREENS):
        for img,shot in zip(images,data['screens']):
            dst=folder/'screens'/(shot[0]+'.jpg')
            if img!=dst: img.replace(dst)
    baseline_path=baseline_path or DOC/'audit-baseline.json'
    baseline=json.loads(baseline_path.read_text('utf8')) if baseline_path.exists() else {}
    data['absent']=compare(data,baseline)
    data['changes']=dict(Counter(r['change'] for r in data['issues']))
    data['files']=len(inventory)
    data['version']=re.search(r'version = "([^"]+)"',(base/'zh/Modules/ChineseUpdate.lua').read_text('utf8'))[1]
    data['problems']=problems
    data['issues'].sort(key=lambda r:(r['change']!='regression',r['change']!='new',list(STATUS).index(r['status']),-r['count'],r['page'],r['key']))
    blockers=[r for r in data['issues'] if r['status'] not in ('technical','pending','internal','candidate')]
    data['verdict']='采集未完成' if problems else ('未通过全量汉化验收' if blockers else '自动检查通过，仍须复核待核项与截图')
    snapshot=dict(version=data['version'],issues=sorted(r['code'] for r in data['issues']),
                  known=sorted({r['origin'] for r in data['issues']}),translated=data.pop('translated'))
    (folder/'snapshot.json').write_text(json.dumps(snapshot,indent=1),encoding='utf8')
    (folder/'report.json').write_text(json.dumps(data,ensure_ascii=False),encoding='utf8')
    md=summary(data)
    (folder/'summary.md').write_text(md,encoding='utf8')
    # Inline JSON works from file:// and cannot close the script block with data.
    view=(HERE/'audit.html').read_text('utf8')
    payload=json.dumps([STATUS,data],ensure_ascii=False).replace('<',r'\u003c')
    (folder/'index.html').write_text(view.replace('__REPORT__',payload),encoding='utf8')
    print(md)
    if problems: raise ValueError('; '.join(problems))
    if data['changes'].get('regression'): return 3
    if strict and blockers: return 2
    return 0

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('mode',choices=['collect','report'])
    parser.add_argument('base',type=Path)
    parser.add_argument('--baseline',type=Path)
    parser.add_argument('--strict',action='store_true')
    args=parser.parse_args()
    if args.mode=='collect': collect(args.base)
    else: sys.exit(report(args.base,args.strict,args.baseline))

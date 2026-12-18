"""Build reviewed-source indexes from PoE2DB. Keep the web cache outside the checkout."""
from collections import defaultdict, Counter
from pathlib import Path
import argparse, json, re, html, subprocess, time, hashlib

ROOT = Path(__file__).resolve().parents[2]
PAGES = """Items Unique_item Keywords Modifiers Ascendancy_class Skill_Gems Support_Gems Spirit_Gems Rings Claws Daggers Wands One_Hand_Swords One_Hand_Axes One_Hand_Maces Sceptres Spears Flails Bows Staves Two_Hand_Swords Two_Hand_Axes Two_Hand_Maces Quarterstaves Crossbows Traps Talismans Quivers Tower_Shields Targes Bucklers Crest_Shields Foci Gloves Boots Body_Armours Helmets Amulets Belts Life_Flasks Mana_Flasks Charms Jewels Lineage_Supports Liquid_Emotions Quest Fireball Buff Monster Gem""".split()
CJK = re.compile('[\u3400-\u9fff]')
NUM = re.compile(r'\(\d+(?:\.\d+)?[—–-]\d+(?:\.\d+)?\)|\d+(?:\.\d+)?')
records = defaultdict(lambda: defaultdict(lambda: defaultdict(set)))
sources = {}
def clean(s):
    return ' '.join(html.unescape(re.sub(r'<[^>]*>', '', s)).split()).strip()

def pair(kind, a, b, ref):
    if kind == 'stats':
        split = lambda s: re.split(r'<br\s*/?>|\r?\n', s, flags=re.I)
        x, y = split(a), split(b)
        if len(x) > 1 or len(y) > 1:
            if len(x) == len(y):
                for p, q in zip(x,y): pair(kind,p,q,ref)
            return
    a, b = clean(a), clean(b)
    if not a or not b or not CJK.search(b) or CJK.search(a) or a == b or len(a)>700:
        return
    if kind in ('stats','descriptions') and NUM.findall(a) != NUM.findall(b):
        return
    if kind == 'stats':
        a,b = NUM.sub('#',a), NUM.sub('#',b)
        if re.search('[a-zA-Z]',b) or '\n' in a or '#' not in a and len(a)<3:
            return
    records[kind][a][b].add(ref)

def read(page, lang, cache, refresh):
    path = cache / f'{lang}_{page}.html'
    if refresh or not path.exists():
        time.sleep(1)
        raw = subprocess.check_output(['curl','--retry','2','-fsSL','--max-time','90',f'https://poe2db.tw/{lang}/{page}'])
        if b'<title>' not in raw or len(raw)<12000 or b'</html>' not in raw:
            raise ValueError(f'incomplete page: {page}')
        path.write_bytes(raw)
    raw = path.read_bytes()
    sources[f'{lang}/{page}'] = hashlib.sha256(raw).hexdigest()
    return raw.decode('utf8')

def indexed(s, lang, page):
    data = defaultdict(list)
    for tag in re.finditer(r'<a [^>]*?href="([^"#?]+)"[^>]*>(.*?)</a>',s,re.S):
        slug, value = tag.groups()
        if not value or '<img' in value: continue
        slug=slug.removeprefix('/'+lang+'/')
        if not re.fullmatch(r"[\w.%~'-]+",slug): continue
        attr=tag.group(0).split('>',1)[0]
        kind=None
        if 'class="whiteitem' in attr: kind='bases'
        elif 'class="uniqueName"' in value:
            kind='unique'
            value=re.search('uniqueName">([^<]+)',value)
            if not value: continue
            value=value[1]
        elif 'class="PassiveSkills"' in attr: kind='passives'
        elif 'class="strong fontinSmallCaps"' in attr: kind='keywords'
        elif 'class="ItemClasses ' in attr: kind='classes'
        elif re.search(r'class="(Marauder|Sorceress|Warrior|Witch|Ranger|Shadow|Mercenary|Duelist|Monk|Huntress|Druid|Templar)"',attr): kind='classes'
        elif re.search('class="gem(_[a-z]+|item)"',attr): kind='gems'
        elif 'class="WorldAreas"' in attr: kind='areas'
        elif 'class="BuffDefinitions"' in attr and page=='Buff': kind='buffs'
        elif 'class="MonsterVarieties"' in attr and page=='Monster': kind='monsters'
        if page=='Buff' and kind!='buffs': continue
        if page=='Monster' and kind!='monsters': continue
        if not kind: continue
        mods,desc=[], ''
        if kind in ('passives','unique','bases','gems') and page!='Quest':
            tail=s[tag.end():tag.end()+10000]
            part=re.split(r'<div class="(?:col|d-flex border-top rounded)"|</tr>|<tr[ >]',tail,maxsplit=1)[0]
            if kind=='gems':
                m=re.search(r'<div class="default">.*?</div>(?:<div>[^<>]*\d[^<>]*</div>)?(.+?)(?:<div>|</div>)',part,re.S)
                if m and len(clean(m[1]))>5: desc=m[1]
            else:
                mods=re.findall(r'<div class="(?:implicitMod|explicitMod)">(.*?)</div>',part,re.S)
        data[(kind,slug)].append((value,mods,desc))
    return data

def mods(s):
    table = defaultdict(set)
    for block in s.split('new ModsView(')[1:]:
        data = json.JSONDecoder().raw_decode(block)[0]
        for group, items in data.items():
            if not isinstance(items,list): continue
            for item in items:
                if not isinstance(item,dict) or not item.get('ModFamilyList') or not item.get('str'): continue
                fingerprint=(group,tuple(item['ModFamilyList']),item.get('Level'),item.get('ModGenerationTypeID'),
                             tuple(NUM.findall(clean(item['str']))))
                table[fingerprint].add(item['str'])
    return table

def collect(cache, refresh):
    for page in ['The_Spires_of_Deshar','The_Venom_Crypts','The_Azak_Bog','Valley_of_the_Titans','Halls_of_the_Dead','Eye_of_Hinekora']:
        names=[]
        for lang in ['us','cn']:
            text=read(page,lang,cache,refresh)
            pos=text.index('<div class="property">Id:')
            key=re.search(r"colourDefault'>([^<]+)",text[pos:pos+100])[1]
            label=re.search(r'<span class="lc">([^<]+)',text[pos-500:pos])[1]
            names.append((key,label))
        if names[0][0]==names[1][0]:
            en=names[0][1].removeprefix('The ').replace('Halls of the Dead','Halls Of The Dead')
            pair('areas',en,names[1][1],page+'/'+names[0][0])
    for page in PAGES:
        en,cn=[read(page,lang,cache,refresh) for lang in ('us','cn')]
        # Same keyword popup identifier within one pair of pages, regardless of word order.
        def labels(text):
            groups=defaultdict(set)
            for key,term in re.findall(r'<span class="KeywordPopups" data-hover="([^"]+)">([^<>]+)</span>',text):
                groups[key].add(clean(term))
            return groups
        x,y=labels(en),labels(cn)
        for key in x.keys() & y.keys():
            if len(x[key])==len(y[key])==1:
                pair('tags',next(iter(x[key])),next(iter(y[key])),page+'/KeywordPopups')
        if page=='Fireball':
            for category,pattern in [('stats',r'<div class="explicitMod">(.*?)</div>'),
                                     ('tags',r'<span class="ItemType align-middle">(.*?)</span>')]:
                rows=[[v for v in re.findall(pattern,s) if 'secondary collapse' not in v] for s in (en,cn)]
                if len(rows[0])==len(rows[1]):
                    for a,b in zip(*rows): pair(category,a,b,'Fireball/Fireball')
        us,zh=indexed(en,'us',page),indexed(cn,'cn',page)
        for kind,slug in sorted(us.keys() & zh.keys()):
            key=kind,slug
            if len(us[key])!=len(zh[key]): continue
            for a,b in zip(us[key],zh[key]):
                ref=page+'/'+slug
                if kind!='gems': pair(kind,a[0],b[0],ref)
                if len(a[1])==len(b[1]):
                    for x,y in zip(a[1],b[1]): pair('stats',x,y,ref)
                if a[2] and b[2]: pair('descriptions',a[2],b[2],ref)
        m1,m2=mods(en),mods(cn)
        for k in m1.keys() & m2.keys():
            if len(m1[k])==len(m2[k])==1:
                pair('stats',next(iter(m1[k])),next(iter(m2[k])),page+'/'+','.join(k[1]))

def tree_source():
    versions=(ROOT/'src/GameVersions.lua').read_text('utf8')
    version=re.search(r'treeVersionList = \{([^}]+)\}',versions)[1]
    return (ROOT/'src/TreeData'/re.findall(r'"(\d+_\d+)"',version)[-1]/'tree.lua').read_text('utf8')

def collect_trees(cache, refresh):
    # A legacy name requires the same numeric key, string identifier and English name
    # in the active release. Never transfer changed stat lines from an older tree.
    active={}
    for block in re.split(r'^\t\t\[\d+\]=\{',tree_source(),flags=re.M):
        entry=dict(re.findall(r'^\t\t\t(name|skill|stringId)="?([^",\r\n]+)',block,re.M))
        if set(entry)!={'name','skill','stringId'}: continue
        stats=re.search(r'^\t\t\tstats=\{(.*?)^\t\t\t\}',block,re.M|re.S)
        active[entry['skill']]=(entry['stringId'],entry['name'],set(re.findall(r'^\s*\[\d+\]="(.*?)"',stats[1],re.M)) if stats else set())
    def read_tree(ver,lang):
        path=cache/f'tree_{ver}_{lang}.json'
        url=f'https://poe2db.tw/data/passive-skill-tree/{ver}/data_{lang}.json?25'
        if refresh or not path.exists():
            time.sleep(1)
            raw=subprocess.check_output(['curl','--retry','2','-fsSL','--max-time','75',url])
            if len(json.loads(raw)['nodes'])<3000: raise ValueError('Incomplete tree data')
            path.write_bytes(raw)
        raw=path.read_bytes()
        sources[url]=hashlib.sha256(raw).hexdigest()
        return json.loads(raw)['nodes']
    def plain(v):
        return re.sub(r'\[([^]]+)\]',lambda m:m[1].split('|')[-1],v).strip()
    seen=set()
    for ver in ('1.0','0.5','0.4','0.3'):
        en,zh=[read_tree(ver,lang) for lang in ('us','cn')]
        for key in sorted(active.keys() & en.keys() & zh.keys()):
            if key in seen: continue
            a,b=en[key],zh[key]
            ident,name,stats=active[key]
            if any(str(x.get('skill'))!=key or x.get('id')!=ident for x in (a,b)): continue
            if name!=a.get('name') or not CJK.search(b.get('name','')): continue
            ref=f'data/passive-skill-tree/{ver}/data_cn.json?25#{key}'
            if name not in records['passives']: pair('passives',name,b['name'],ref)
            elif not any(not r.startswith('data/') for refs in records['passives'][name].values() for r in refs):
                pair('passives',name,b['name'],ref)
            seen.add(key)
            if len(a.get('stats',[]))!=len(b.get('stats',[])): continue
            for x,y in zip(a.get('stats',[]),b.get('stats',[])):
                x,y=plain(x),plain(y)
                if x in stats and not re.search('[a-zA-Z{}]',y) and NUM.findall(x)==NUM.findall(y):
                    pair('treeStats',x,y,ref)
    if len(seen)<3000: raise ValueError("Tree format or identifiers changed")

def inventory():
    def folder(directory,pattern):
        return set(n for f in (ROOT/'src/Data'/directory).rglob('*.lua') for n in re.findall(pattern,f.read_text('utf8'),re.M))
    tree=tree_source()
    monsters=set(re.findall(r'^\s*name = "([^"]+)"',(ROOT/'src/Data/Spectres.lua').read_text('utf8'),re.M))
    return {'monsters':monsters,'bases':folder('Bases',r'^\s*name = "([^"]+)"'),
            'unique':folder('Uniques',r'\[\[\s*\n([^\n]+)'),
            'passives':set(re.findall(r'^\t\t\tname="([^"]+)"',tree,re.M)),
            'descriptions':folder('Skills',r'^\s*description = "([^"]+)"')}

def emit():
    quote=lambda s:json.dumps(s,ensure_ascii=False)
    chunks=['-- Generated by tools/zh-CN/catalog.py. References are cn/<index page>/<slug or modifier family>.','local t = {}']
    confirmed={}
    pending={'interface':{s:'简中索引未找到唯一匹配' for s in ['Chaotic Might','Dodge','Guardian','Kriar Village','Khari Crossing','Qimah','Militant Faith','Devotion']}}
    for kind, entries in sorted(records.items()):
        chunks.append(f't.{kind} = {{')
        confirmed[kind]={}
        for a,options in sorted(entries.items()):
            if len(options)!=1:
                pending.setdefault(kind,{})[a]='多个简中对应，待消歧'
                continue
            b,refs=next(iter(options.items()))
            confirmed[kind][a]=b
            chunks.append(f'\t[{quote(a)}] = {quote(b)}, -- {min(refs)}')
        chunks.append('}')
    inv=inventory()
    totals={}
    for k, names in inv.items():
        known=confirmed.get(k,{})
        for a in sorted(names):
            if a not in known: pending.setdefault(k,{}).setdefault(a,'当前简中索引未找到唯一对应')
        totals[k]={'matched':len(names.intersection(known)),'total':len(names)}
    for source,key in [('buffs','Adrenaline'),('buffs','Covered in Frost'),('buffs','Unnerve'),('keywords','Overwhelm')]:
        if key not in confirmed[source]:
            raise ValueError(f'Review missing term {key} in {source}')
    if confirmed['bases'].get('Two-Stone Ring')!='双玉戒指' or confirmed['unique'].get('Headhunter')!='猎首':
        raise ValueError('Unexpected source layout')
    chunks.append("t.pending = {")
    for a in sorted(set().union(*(set(entries) for entries in pending.values()))):
        chunks.append(f'\t[{quote(a)}] = true,')
    chunks.append("}")
    chunks.append('return t')
    (ROOT/'src/Localization/Catalog.lua').write_text('\n'.join(chunks)+'\n',encoding='utf8')
    for name,obj in [('source-index',{'version':json.loads(Path(__file__).with_name('baseline.json').read_text())['version'],'sha256':sources,'counts':totals}),
                     ('pending',pending)]:
        (ROOT/f'docs/zh-CN/{name}.json').write_text(json.dumps(obj,indent=2,ensure_ascii=False,sort_keys=True)+'\n',encoding='utf8')
    print({k:len(v) for k,v in confirmed.items()},totals)

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('cache',type=Path)
    parser.add_argument('--refresh',action='store_true')
    args=parser.parse_args()
    args.cache.mkdir(exist_ok=True,parents=True)
    collect(args.cache,args.refresh)
    collect_trees(args.cache,args.refresh)
    emit()

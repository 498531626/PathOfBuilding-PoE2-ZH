"""Offline tests for UI source detection, reporting and translation regression handling."""
import json
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import TestCase, main
from unittest.mock import patch
import audit as a

class AuditTests(TestCase):
    def test_literals(self):
        sample = '''-- tooltip="not shown"
--[=[ ButtonControl(nil,{}, "ignore") ]=]
x:ButtonControl({ "LEFT", c, "RIGHT" }, {1,2}, "Save", callback)
x:DropDownControl(nil,{},{"Name", "Level"})
x:AddLine(16, string.format("Gain %d", n))
local t={label='Label', tooltip=[=[Multiple
lines]=]}
local data={var="Condition:Burning"}
'''
        rows=list(a.literals(sample))
        self.assertEqual(rows,[('source',3,'Save'),('source',4,'Name'),('source',4,'Level'),
                               ('fragment',5,'Gain %d'),('source',6,'Label'),('source',6,'Multiple\nlines'),
                               ('candidate',8,'Condition:Burning')])
        self.assertEqual(a.classify('candidate',rows[-1][2]),'internal')

    def test_mixed(self):
        self.assertEqual(a.classify('draw','按 Ctrl+C 复制'), 'technical')
        self.assertEqual(a.classify('draw','按 Ctrl+C Copy'), 'english')
        self.assertEqual(a.classify('tooltip','词缀 +15%'), '')
        self.assertEqual(a.classify('tooltip','Dodge（译名待核）'), 'pending')
        self.assertEqual(a.classify('draw','中文�'), 'encoding')
        self.assertEqual(a.classify('overlap','中文'), 'overlap')
        self.assertEqual(a.classify('source','Save'), 'source')

    def sample(self,text):
        return a.classify_events([['text','draw','TREE','a:1','Level 3',text,''],['done']])

    def test_regression(self):
        old=self.sample('等级 3')
        lost=self.sample('Level 3')
        a.compare(lost,old)
        self.assertEqual(lost['issues'][0]['change'],'regression')
        new=self.sample('Level 3')
        a.compare(new,{'issues':[]})
        self.assertEqual(new['issues'][0]['change'],'new')

    def test_group_and_link(self):
        events=[['text','draw','GEMS','a','Cost: 22','Cost: 22',''],
                ['text','draw','GEMS','b','Cost: 21','Cost: 21',''],
                ['text','source','SkillsTab','src/A.lua:10','Cost: 22','Cost: 22',''],['done']]
        row=a.classify_events(events)['issues'][0]
        self.assertEqual(row['count'],2)
        self.assertEqual(row['examples'],['a','b'])
        self.assertEqual(row['links'],['src/A.lua:10'])

    def test_partial(self):
        with self.assertRaises(ValueError): a.classify_events([['screen','TREE',1,2]])
        with self.assertRaises(ValueError): a.classify_events([['fatal','GEMS','error']])
        self.assertTrue(a.validate(self.sample('Level 3'),{},1))

    def test_strict_and_html(self):
        with TemporaryDirectory() as tmp:
            base=Path(tmp)
            folder=base/'audit'
            (folder/'screens').mkdir(parents=True)
            (folder/'inventory.json').write_text('{"file":1}')
            for n,screen in enumerate(a.SCREENS):
                (folder/'screens'/f'{n:03}.jpg').touch()
            (base/'zh/Modules').mkdir(parents=True)
            (base/'zh/Modules/ChineseUpdate.lua').write_text('version = "test"')
            events=[['screen',p,1,2] for p in a.SCREENS]+[['count',p,1,0] for p in a.GROUPS]
            events += [['control','TREE','control']]
            events += [['text',k,'TREE','a','</script>','</script>',''] for k in ('draw','option','tooltip','source')]
            (base/'zh/audit-events.jsonl').write_text('\n'.join(map(json.dumps,events+[['done']])))
            with patch('builtins.print'):
                self.assertEqual(a.report(base,False,base/'none'),0)
                self.assertEqual(a.report(base,True,base/'none'),2)
            self.assertNotIn('"</script>"',(folder/'index.html').read_text('utf8'))

if __name__=='__main__': main()

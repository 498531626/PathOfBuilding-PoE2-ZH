"""Run offline. These exercise orchestration gates; the packaged app is tested separately."""
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import TestCase, main
from unittest.mock import patch
from subprocess import CalledProcessError
import json, os
import prepare as p

class Scenarios(TestCase):
    def setUp(self):
        self.baseline=json.loads(p.BASE.read_text())
        self.release=dict(tag_name='v999.1.0',prerelease=False,draft=False,published_at='test',
                          assets=[dict(name=p.ASSET,digest='sha256:'+'a'*64)])

    def test_current(self):
        self.release['tag_name']=self.baseline['version']
        self.assertIsNone(p.plan(self.release,self.baseline))
        self.release['draft']=True
        with self.assertRaises(ValueError): p.plan(self.release,self.baseline)

    def simulate(self,failure):
        with TemporaryDirectory() as d:
            tmp=Path(d)
            src=tmp/'src'
            (src/'Modules').mkdir(parents=True)
            (src/'Modules/ChineseUpdate.lua').write_text('version = "v1.2.3-zh.1"')
            docs=tmp/'docs/zh-CN'
            docs.mkdir(parents=True)
            for name in ('source-index','pending','gems-pending'):
                (docs/(name+'.json')).write_text('{"counts":{}}')
            output=tmp/'output'
            def runner(*args,**kw):
                if failure and any(failure in str(arg) for arg in args):
                    raise CalledProcessError(1,args)
                if 'verify.ps1' in str(args):
                    audit=tmp/'tests/audit'
                    audit.mkdir(parents=True)
                    state={'problems':[],'changes':{},'verdict':'review'}
                    if failure=='lost_translation': state['changes']['regression']=1
                    (audit/'report.json').write_text(json.dumps(state))
                    (audit/'summary.md').write_text('QA')
            def package(source,dest): (dest/'test.zip').write_text("test")
            with patch.object(p,'BASE',tmp/'base'),patch.object(p,'SRC',src),patch.object(p,'package',package),\
                    patch.object(p,'digest',return_value='a'*64),patch.object(p,'git',return_value=''),\
                    patch.dict(os.environ,GITHUB_OUTPUT=str(output)):
                info=p.plan(self.release,self.baseline)
                if failure:
                    with self.assertRaises(ValueError if failure=='lost_translation' else CalledProcessError):
                        p.prepare(info,tmp,runner)
                    self.assertFalse(output.exists())
                else:
                    p.prepare(info,tmp,runner)
                    self.assertIn('version=v999.1.0',output.read_text())
                    self.assertTrue((tmp/'review/audit/report.json').exists())

    def test_conflict(self): self.simulate("merge")
    def test_source_unavailable(self): self.simulate("catalog.py")
    def test_regression(self): self.simulate("verify.ps1")
    def test_translation_regression(self): self.simulate("lost_translation")
    def test_success(self): self.simulate(None)

if __name__=='__main__': main()

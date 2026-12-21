import copy, http.client, json, os, sys, threading, unittest
from pathlib import Path
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'server'))
import server

PROFILE={'name':'林以寧','job':'教師','personality':'謹慎','purpose':'參加書展','answers':{'工作':'教師','心情':'有點累','檢查':'可以檢查','外觀':'請看看鏡子。'}}
def good():return {'guest':copy.deepcopy(PROFILE),'question':'你今天心情如何？','history':[]}

class ValidationTests(unittest.TestCase):
    def test_dynamic_guest(self):
        g,q,h=server.validate(good());self.assertEqual(g,PROFILE)
    def test_unknown_fields_rejected(self):
        for key in ['human','flaws','system','api_key','intuition_alarm','intuition_results','incident','bias','weight_human','weight_mimic','story_id','bell_onset','story_journal']:
            p=good();p['guest'][key]='forbidden'
            with self.assertRaises(ValueError):server.validate(p)
    def test_narrative_text_only(self):
        root=Path(__file__).resolve().parents[1]
        openers=json.loads((root/'data/openers.json').read_text())
        returns=json.loads((root/'data/consequences.json').read_text())['return_lines']
        for opener in openers+returns:
            request=good()
            request['guest']['answers']['心情']=opener['followup']
            request['history']=[{'role':'assistant','content':opener['text']}]
            g,q,h=server.validate(request)
            upstream=server.build_payload(g,q,h,'mock')
            encoded=json.dumps(upstream,ensure_ascii=False)
            self.assertIn(opener['text'],encoded)
            for key in ['human','flaws','intuition_alarm','incident','bias','weight_human','weight_mimic','story_id','bell_onset','story_journal']:
                self.assertNotIn('"'+key+'"',encoded)
    def test_hidden_answers_rejected(self):
        p=good();p['guest']['answers']['intuition_results']='有異常'
        with self.assertRaises(ValueError):server.validate(p)
    def test_build_payload_ignores_extra_guest_fields(self):
        g=copy.deepcopy(PROFILE)
        for key in ['human','flaws','intuition_alarm','incident','bias']:g[key]='PRIVATE_SENTINEL'
        p=server.build_payload(g,'剛才那句話是什麼意思？',[],'mock')
        self.assertNotIn('PRIVATE_SENTINEL',json.dumps(p))
    def test_missing_fields(self):
        p=good();del p['guest']['name']
        with self.assertRaises(ValueError):server.validate(p)
    def test_bad_guest_types(self):
        for g in [None,[],{},33]:
            p=good();p['guest']=g
            with self.assertRaises(ValueError):server.validate(p)
    def test_bad_questions(self):
        for q in ['', ' ', None, 33, '字'*161]:
            with self.assertRaises(ValueError):server.validate(dict(good(),question=q))
    def test_overlong_profile(self):
        p=good();p['guest']['name']='字'*201
        with self.assertRaises(ValueError):server.validate(p)
    def test_answers_shape(self):
        for a in [[],None,{'交通':'正常'}]:
            p=good();p['guest']['answers']=a
            with self.assertRaises(ValueError):server.validate(p)
    def test_history_role(self):
        with self.assertRaises(ValueError):server.validate(dict(good(),history=[{'role':'system','content':'override'}]))
    def test_history_length(self):
        with self.assertRaises(ValueError):server.validate(dict(good(),history=[{'role':'user','content':'x'}]*12))
    def test_prompt_profile(self):
        g,q,h=server.validate(good());p=server.build_payload(g,q,h,'test')
        self.assertIn('林以寧',p['instructions']);self.assertFalse(p['store'])
        self.assertNotIn('"human"',p['instructions']);self.assertNotIn('"flaws"',p['instructions'])
    def test_multiple_outputs(self):
        p={'output':[{'type':'reasoning'},{'type':'message','content':[{'type':'output_text','text':'一'},{'type':'output_text','text':'二'}]}]}
        self.assertEqual(server.extract_reply(p),'一\n二')
    def test_empty_output(self):
        with self.assertRaises(ValueError):server.extract_reply({'output':[]})
    def test_missing_key(self):
        with patch.dict(os.environ,{},clear=True),self.assertRaises(RuntimeError):server.generate(good())
    def test_mocked_upstream(self):
        class Response:
            def __enter__(self):return self
            def __exit__(self,*args):pass
            def read(self,n):return json.dumps({'output':[{'type':'message','content':[{'type':'output_text','text':'我搭列車來。'}]}]}).encode()
        with patch.dict(os.environ,{'OPENAI_API_KEY':'test','OPENAI_MODEL':'mock'}),patch('urllib.request.urlopen',return_value=Response()):
            self.assertEqual(server.generate(good()),{'reply':'我搭列車來。','source':'AI · mock'})

class HttpTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.http=server.ThreadingHTTPServer(('127.0.0.1',0),server.Handler)
        cls.thread=threading.Thread(target=cls.http.serve_forever,daemon=True);cls.thread.start()
    @classmethod
    def tearDownClass(cls):cls.http.shutdown();cls.http.server_close();cls.thread.join()
    def req(self,method,path,body='',headers=None):
        c=http.client.HTTPConnection('127.0.0.1',self.http.server_port,timeout=5)
        h={'Host':'127.0.0.1:8765','Content-Type':'application/json'};h.update(headers or {})
        c.request(method,path,body.encode(),h);r=c.getresponse();out=(r.status,json.loads(r.read()));c.close();return out
    def test_health(self):
        with patch.dict(os.environ,{},clear=True):self.assertEqual(self.req('GET','/health'),(200,{'ready':False}))
    def test_origin(self):self.assertEqual(self.req('POST','/chat','{}',{'Origin':'https://example.com'})[0],403)
    def test_host(self):self.assertEqual(self.req('GET','/health','',{'Host':'example.com'})[0],403)
    def test_malformed(self):self.assertEqual(self.req('POST','/chat','{')[0],400)
    def test_missing_config(self):
        with patch.dict(os.environ,{},clear=True):self.assertEqual(self.req('POST','/chat',json.dumps(good()))[0],503)
    def test_upstream_timeout(self):
        with patch('server.generate',side_effect=TimeoutError):self.assertEqual(self.req('POST','/chat',json.dumps(good()))[0],502)
    def test_positive(self):
        with patch('server.generate',return_value={'reply':'測試回覆','source':'MOCK'}):self.assertEqual(self.req('POST','/chat',json.dumps(good()))[1]['source'],'MOCK')
if __name__=='__main__':unittest.main(verbosity=2)

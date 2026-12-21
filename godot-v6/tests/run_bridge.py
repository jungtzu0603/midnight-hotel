import sys,threading,subprocess,json,os,shutil
from pathlib import Path
project=Path(__file__).resolve().parents[1]
godot=sys.argv[1] if len(sys.argv)>1 else os.environ.get('GODOT',shutil.which('godot'))
if not godot:raise SystemExit('Pass the Godot 4.5.1 executable path as the first argument.')
sys.path.insert(0,str(project/'server'))
import server

def fake_generate(payload):
    g,q,h=server.validate(payload)
    assert 'DO_NOT_SEND_V5_PRIVATE_SENTINEL' not in json.dumps(payload)
    (project/'evidence/request_whitelist.json').write_text(json.dumps(payload,ensure_ascii=False,indent=2))
    assert set(payload['guest']) == {'name','job','purpose','personality','answers'}
    assert len(h)>0 and h[0]['role']=='assistant'
    assert all(key not in payload['guest'] for key in ['human','flaws','intuition_alarm','incident','bias','weight_human','weight_mimic'])
    assert all('有異常' not in x['content'] and '無明顯異常' not in x['content'] for x in h)
    return {'reply':g['name']+'，工作 '+g['job'],'source':'MOCK · transport test'}
server.generate=fake_generate
http=server.ThreadingHTTPServer(('127.0.0.1',8765),server.Handler)
t=threading.Thread(target=http.serve_forever,daemon=True);t.start()
try:
    r=subprocess.run([godot,'--headless','--path',str(project),'--script','tests/client_probe.gd'],capture_output=True,text=True,timeout=20)
    (project/'evidence/client_proxy_test.txt').write_text(r.stdout+r.stderr)
    print(r.stdout+r.stderr)
    if r.returncode:raise SystemExit(r.returncode)
finally:http.shutdown();http.server_close();t.join()

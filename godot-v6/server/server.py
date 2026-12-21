"""Local-only LLM proxy. Python 3.10+, standard library only. No key is stored."""
import json, os, threading, urllib.request, urllib.error
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROMPT = (ROOT/'server/role_prompt.txt').read_text(encoding='utf-8')
SLOTS = threading.BoundedSemaphore(2)

def validate(payload):
    if not isinstance(payload, dict): raise ValueError('請傳送 JSON 物件')
    guest = payload.get('guest')
    fields = ('name','job','personality','purpose','answers')
    if not isinstance(guest,dict) or set(guest) != set(fields): raise ValueError('角色資料無效')
    clean_guest = {}
    for field in fields[:-1]:
        value=guest[field]
        if not isinstance(value,str) or not value.strip() or len(value)>200: raise ValueError('角色欄位無效')
        clean_guest[field]=value
    answers=guest['answers']
    topics={'工作','心情','檢查','外觀'}
    if not isinstance(answers,dict) or set(answers)!=topics: raise ValueError('預設回答無效')
    if any(not isinstance(v,str) or not v.strip() or len(v)>400 for v in answers.values()): raise ValueError('預設回答過長')
    clean_guest['answers']=dict(answers)
    q = payload.get('question')
    if not isinstance(q,str) or not q.strip() or len(q)>160: raise ValueError('問題需為 1 至 160 字')
    history = payload.get('history', [])
    if not isinstance(history,list) or len(history)>11: raise ValueError('對話紀錄過長')
    clean = []
    for item in history:
        if not isinstance(item,dict) or item.get('role') not in ('user','assistant'): raise ValueError('對話角色無效')
        content = item.get('content')
        if not isinstance(content,str) or len(content)>600: raise ValueError('對話內容無效')
        clean.append({'role':item['role'],'content':content})
    return clean_guest, q.strip(), clean

def build_payload(guest, question, history, model):
    # The hidden answer, scoring and ending are never sent to the model.
    public = {k:guest[k] for k in ('name','job','personality','purpose','answers')}
    return {'model':model, 'instructions':PROMPT+'\n角色設定：'+json.dumps(public,ensure_ascii=False),
            'input':history+[{'role':'user','content':question}], 'max_output_tokens':600, 'store':False}

def extract_reply(response):
    parts=[]
    for item in response.get('output',[]):
        if item.get('type')=='message':
            for c in item.get('content',[]):
                if c.get('type')=='output_text' and isinstance(c.get('text'),str): parts.append(c['text'])
    answer='\n'.join(parts).strip()
    if not answer: raise ValueError('模型未回傳文字')
    return answer[:600]

def generate(payload):
    guest,q,history=validate(payload)
    key=os.environ.get('OPENAI_API_KEY','').strip()
    model=os.environ.get('OPENAI_MODEL','').strip()
    if not key or not model: raise RuntimeError('請設定 OPENAI_API_KEY 與 OPENAI_MODEL')
    body=json.dumps(build_payload(guest,q,history,model),ensure_ascii=False).encode('utf-8')
    req=urllib.request.Request('https://api.openai.com/v1/responses',data=body,
        headers={'Authorization':'Bearer '+key,'Content-Type':'application/json'},method='POST')
    with urllib.request.urlopen(req,timeout=20) as response:
        data=json.loads(response.read(1024*1024))
    return {'reply':extract_reply(data),'source':'AI · '+model}

class Handler(BaseHTTPRequestHandler):
    def log_message(self, format, *args): pass  # Avoid storing player dialogue or credentials.
    def send_json(self,status,payload):
        data=json.dumps(payload,ensure_ascii=False).encode('utf-8')
        self.send_response(status)
        self.send_header('Content-Type','application/json; charset=utf-8')
        self.send_header('Content-Length',str(len(data)))
        self.end_headers()
        try: self.wfile.write(data)
        except (BrokenPipeError,ConnectionResetError): pass
    def allowed(self):
        return self.headers.get('Host') in ('127.0.0.1:8765','localhost:8765') and not self.headers.get('Origin')
    def do_GET(self):
        if not self.allowed(): return self.send_json(403,{'error':'僅限本機 Godot 客戶端'})
        if self.path!='/health': return self.send_json(404,{'error':'找不到路徑'})
        self.send_json(200,{'ready':bool(os.environ.get('OPENAI_API_KEY') and os.environ.get('OPENAI_MODEL'))})
    def do_POST(self):
        if not self.allowed(): return self.send_json(403,{'error':'僅限本機 Godot 客戶端'})
        if self.path!='/chat': return self.send_json(404,{'error':'找不到路徑'})
        if not SLOTS.acquire(blocking=False): return self.send_json(429,{'error':'請稍後再試'})
        try:
            if self.headers.get('Content-Type','').split(';')[0]!='application/json': raise ValueError('請使用 JSON')
            length=int(self.headers.get('Content-Length','0'))
            if not 0<length<=16384: raise ValueError('請求大小無效')
            self.connection.settimeout(5)
            payload=json.loads(self.rfile.read(length))
            self.send_json(200,generate(payload))
        except (ValueError,TypeError,UnicodeError): self.send_json(400,{'error':'輸入格式無效'})
        except RuntimeError: self.send_json(503,{'error':'API 尚未設定，遊戲將使用離線備援'})
        except Exception: self.send_json(502,{'error':'上游服務無法使用，遊戲將使用離線備援'})
        finally: SLOTS.release()

if __name__=='__main__':
    print('午夜旅館代理：http://127.0.0.1:8765（僅本機）')
    print('即時 AI：'+('已設定，尚需實測' if os.environ.get('OPENAI_API_KEY') and os.environ.get('OPENAI_MODEL') else '未設定；遊戲可離線運作'))
    ThreadingHTTPServer(('127.0.0.1',8765),Handler).serve_forever()

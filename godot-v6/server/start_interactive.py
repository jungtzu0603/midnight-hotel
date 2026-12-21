"""Prompt locally; do not paste secrets into chat or commit them to source."""
import os, getpass, runpy
from pathlib import Path
os.environ['OPENAI_API_KEY']=getpass.getpass('API key（輸入不顯示、不存檔）：').strip()
os.environ['OPENAI_MODEL']=input('你帳戶可用的模型 ID：').strip()
if not os.environ['OPENAI_API_KEY'] or not os.environ['OPENAI_MODEL']:
    raise SystemExit('未設定完成；請使用遊戲離線模式。')
runpy.run_path(str(Path(__file__).with_name('server.py')),run_name='__main__')

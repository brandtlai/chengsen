#!/usr/bin/env python3
"""
ChengSen - 简约个人网页
为 Jiayu 打造
"""

from flask import Flask, render_template
import markdown
import os

app = Flask(__name__)

def read_markdown():
    """读取README.md文件内容"""
    readme_path = os.path.join(os.path.dirname(__file__), 'README.md')
    try:
        with open(readme_path, 'r', encoding='utf-8') as f:
            content = f.read()
        # 转换markdown为HTML
        html_content = markdown.markdown(
            content,
            extensions=['fenced_code', 'tables', 'toc', 'nl2br']
        )
        return html_content
    except FileNotFoundError:
        return "<p>README.md 文件未找到</p>"

@app.route('/')
def index():
    """首页 - 展示README内容"""
    content = read_markdown()
    return render_template('index.html', content=content)

@app.route('/health')
def health():
    """健康检查端点"""
    return {'status': 'ok'}

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=False)


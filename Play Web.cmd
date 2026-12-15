@echo off
pushd "%~dp0build\web" || exit /b 1
echo Close this window to stop the local game server.
py -3 -c "import http.server as h, webbrowser; server=h.ThreadingHTTPServer(('127.0.0.1',8173), h.SimpleHTTPRequestHandler); webbrowser.open('http://127.0.0.1:8173/'); server.serve_forever()"
if errorlevel 1 pause
popd

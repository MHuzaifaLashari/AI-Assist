import socket
import webbrowser

from waitress import create_server

url = "http://127.0.0.1:5000/"
with socket.socket() as probe:
    running = probe.connect_ex(("127.0.0.1", 5000)) == 0

if not running:
    from run import app

    server = create_server(app, host="127.0.0.1", port=5000)
    from app.services.change_alerts import start
    start(app)
    print("Keep this window open while using DataFlow.", flush=True)

print(url, flush=True)
webbrowser.open(url)
if not running:
    server.run()

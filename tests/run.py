"""Run journal tests from any working directory on a free loopback port."""
import subprocess
import sys
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from os import environ
from pathlib import Path
from threading import Thread

ROOT = Path(__file__).resolve().parents[1]


class Handler(SimpleHTTPRequestHandler):
    def log_error(self, format, *args):
        if self.path != "/favicon.ico":
            super().log_error(format, *args)

    def log_request(self, code="-", size="-"):
        if code not in (200, 304) and self.path != "/favicon.ico":
            super().log_request(code, size)


def main():
    handler = partial(Handler, directory=str(ROOT / "ios/Web"))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        env = dict(environ, SAKOO_TEST_URL=f"http://127.0.0.1:{server.server_port}/index.html")
        try:
            for command in (["iphone.py"], ["iphone.py", "--matrix"], ["cloud.py"], ["volume.py"]):
                print("Running", *command, flush=True)
                subprocess.run([sys.executable, "tests/" + command[0], *command[1:]],
                               cwd=ROOT, env=env, check=True)
        finally:
            server.shutdown()


if __name__ == "__main__":
    main()

import os
from http.server import BaseHTTPRequestHandler, HTTPServer

PR_ID = os.getenv("PR_ID", "local")
APP_ENV = os.getenv("APP_ENV", "dev")


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(b'{"status":"ok"}')
            return

        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.end_headers()
        body = f"""
        <html>
          <body style="font-family: Arial, sans-serif; padding: 2rem;">
            <h1>Ephemeral Preview Environment</h1>
            <p><strong>PR ID:</strong> {PR_ID}</p>
            <p><strong>Environment:</strong> {APP_ENV}</p>
          </body>
        </html>
        """
        self.wfile.write(body.encode("utf-8"))


if __name__ == "__main__":
    server = HTTPServer(("0.0.0.0", 8080), Handler)
    print("Server running on port 8080...")
    server.serve_forever()

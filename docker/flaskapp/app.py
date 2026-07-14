"""
Caso Practico 2 - Kubernetes application.

Small Flask "guestbook" app used to demonstrate persistent storage on AKS:
notes are stored in a SQLite database file under /data, which is backed by
a PersistentVolumeClaim mounted at that path. Notes must survive pod
restarts/rescheduling, proving the PVC is working correctly.
"""

import os
import socket
import sqlite3
from datetime import datetime, timezone

from flask import Flask, redirect, render_template_string, request, url_for

# Path to the SQLite database. In Kubernetes this points to the mount
# path of the PersistentVolumeClaim (see ansible/templates/deployment.yaml.j2).
DATABASE_PATH = os.environ.get("DATABASE_PATH", "/data/notes.db")

app = Flask(__name__)


def get_db():
    conn = sqlite3.connect(DATABASE_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def init_db():
    """Create the notes table if it does not exist yet (idempotent)."""
    os.makedirs(os.path.dirname(DATABASE_PATH), exist_ok=True)
    conn = get_db()
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            content TEXT NOT NULL,
            created_at TEXT NOT NULL
        )
        """
    )
    conn.commit()
    conn.close()


PAGE_TEMPLATE = """<!doctype html>
<html lang="es">
<head>
  <meta charset="UTF-8" />
  <title>Caso Practico 2 - App Kubernetes</title>
  <style>
    body { font-family: Arial, sans-serif; background: #0f172a; color: #e2e8f0; margin: 0; padding: 3rem; }
    .card { max-width: 640px; margin: 0 auto 1.5rem; background: #1e293b; border-radius: 12px; padding: 2rem 2.5rem; box-shadow: 0 10px 30px rgba(0,0,0,.4); }
    h1 { color: #34d399; margin-top: 0; }
    form { display: flex; gap: .5rem; margin-top: 1rem; }
    input[type=text] { flex: 1; padding: .6rem; border-radius: 6px; border: none; }
    button { padding: .6rem 1.2rem; border-radius: 6px; border: none; background: #34d399; color: #0f172a; font-weight: bold; cursor: pointer; }
    ul { line-height: 1.8; padding-left: 1.2rem; }
    .meta { color: #94a3b8; font-size: .85rem; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Caso Practico 2 &mdash; App en Kubernetes (AKS)</h1>
    <p>Aplicaci&oacute;n Flask con almacenamiento persistente (SQLite sobre un PVC).</p>
    <p class="meta">Servida por el pod: <strong>{{ hostname }}</strong></p>
    <form action="{{ url_for('add_note') }}" method="post">
      <input type="text" name="content" placeholder="Escribe una nota..." required />
      <button type="submit">Guardar</button>
    </form>
  </div>
  <div class="card">
    <h2>Notas guardadas ({{ notes|length }})</h2>
    <ul>
      {% for note in notes %}
        <li>{{ note['content'] }} <span class="meta">({{ note['created_at'] }})</span></li>
      {% else %}
        <li class="meta">Todav&iacute;a no hay notas.</li>
      {% endfor %}
    </ul>
  </div>
</body>
</html>
"""


@app.route("/", methods=["GET"])
def index():
    conn = get_db()
    notes = conn.execute("SELECT * FROM notes ORDER BY id DESC").fetchall()
    conn.close()
    return render_template_string(PAGE_TEMPLATE, notes=notes, hostname=socket.gethostname())


@app.route("/notes", methods=["POST"])
def add_note():
    content = request.form.get("content", "").strip()
    if content:
        conn = get_db()
        conn.execute(
            "INSERT INTO notes (content, created_at) VALUES (?, ?)",
            (content, datetime.now(timezone.utc).isoformat()),
        )
        conn.commit()
        conn.close()
    return redirect(url_for("index"))


@app.route("/health")
def health():
    """Used as Kubernetes liveness/readiness probe target."""
    return {"status": "ok"}, 200


# Ensure the schema exists as soon as the module is imported, whether run
# directly or loaded by gunicorn.
init_db()

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)

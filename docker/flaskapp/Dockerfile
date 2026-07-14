# Second application, deployed on AKS. It must be a different image from
# the one used on Podman (webapp/): a Flask "guestbook" backed by SQLite,
# used to demonstrate persistent storage via a PersistentVolumeClaim.

FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

# Directory where the PersistentVolumeClaim will be mounted in Kubernetes.
RUN mkdir -p /data
VOLUME /data

ENV DATABASE_PATH=/data/notes.db

EXPOSE 5000

CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "app:app"]

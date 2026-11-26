FROM python:3.12-slim

WORKDIR /app

RUN useradd -m appuser
USER appuser

COPY --chown=appuser:appuser server.py .

EXPOSE 8080

CMD ["python", "server.py"]

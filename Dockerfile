FROM n8nio/n8n:latest

# Expose n8n port
EXPOSE 5678

# n8n stores data here — mount a volume in production to persist across restarts
VOLUME ["/home/node/.n8n"]

# Health check so Railway/Render knows when the container is ready
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
  CMD wget -qO- http://localhost:5678/healthz || exit 1

CMD ["n8n", "start"]

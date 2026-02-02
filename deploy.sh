#!/bin/bash
# Deploy script for Plex Stack
# Syncs local changes to Unraid/remote server and optionally restarts services

set -e  # Exit on error

# =============================================================================
# CONFIGURATION
# Override these with environment variables or create a deploy.env file
# =============================================================================
# Load deploy.env if it exists
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/deploy.env" ]; then
    source "$SCRIPT_DIR/deploy.env"
fi

# Remote server settings
UNRAID_USER="${UNRAID_USER:-root}"
UNRAID_HOST="${UNRAID_HOST:-192.168.1.100}"
UNRAID_PATH="${UNRAID_PATH:-/mnt/user/appdata/plex-stack}"

# SSH connection string
SSH_TARGET="${UNRAID_USER}@${UNRAID_HOST}"

# Files/directories to exclude from sync
RSYNC_EXCLUDES=(
    '.env'
    'deploy.env'
    '*.log'
    '.git'
    '.gitignore'
    '*.example'
)

# =============================================================================
# SCRIPT
# =============================================================================
LOCAL_PATH="$SCRIPT_DIR"

echo "Deploying Plex Stack to ${UNRAID_HOST}..."
echo ""

# Check if we're in the right directory
if [ ! -f "$LOCAL_PATH/docker-compose.yml" ]; then
    echo "Error: docker-compose.yml not found in current directory"
    exit 1
fi

# Build rsync exclude arguments
EXCLUDE_ARGS=""
for pattern in "${RSYNC_EXCLUDES[@]}"; do
    EXCLUDE_ARGS="$EXCLUDE_ARGS --exclude='$pattern'"
done

# Sync files to remote
echo "Syncing files to ${UNRAID_HOST}:${UNRAID_PATH}..."
eval rsync -avz --progress $EXCLUDE_ARGS "$LOCAL_PATH/" "$SSH_TARGET:$UNRAID_PATH/"

echo ""
echo "Files synced successfully"
echo ""

# Ask if user wants to restart services
read -p "Restart services? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "Restarting services..."
    ssh $SSH_TARGET "cd $UNRAID_PATH && docker-compose down && docker-compose up -d"
    echo ""
    echo "Waiting 10 seconds for services to start..."
    sleep 10
    echo ""
    echo "Service status:"
    ssh $SSH_TARGET "cd $UNRAID_PATH && docker-compose ps"
else
    echo "Skipping service restart"
fi

echo ""
echo "Deploy complete!"
echo ""
echo "Service URLs (replace ${UNRAID_HOST} with your server IP):"
echo "   Plex:         http://${UNRAID_HOST}:32400/web"
echo "   qBittorrent:  http://${UNRAID_HOST}:8080"
echo "   Sonarr:       http://${UNRAID_HOST}:8989"
echo "   Radarr:       http://${UNRAID_HOST}:7878"
echo "   Prowlarr:     http://${UNRAID_HOST}:9696"
echo "   FlareSolverr: http://${UNRAID_HOST}:8191"
echo "   Overseerr:    http://${UNRAID_HOST}:5055"
echo "   Tautulli:     http://${UNRAID_HOST}:8181"
echo "   Bazarr:       http://${UNRAID_HOST}:6767"
echo "   Portainer:    http://${UNRAID_HOST}:9000"
echo ""

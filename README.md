# Plex Automation Stack

Complete Docker Compose setup for automated media management with Plex, including VPN-protected torrenting, automated downloading, and request management.

## What's Included

- **Plex** - Media server with hardware transcoding (Intel Quick Sync)
- **Overseerr** - User-friendly request interface
- **Sonarr** - Automated TV show downloading
- **Radarr** - Automated movie downloading
- **Prowlarr** - Centralized indexer management
- **qBittorrent + Gluetun** - VPN-protected torrent client (Private Internet Access)
- **Bazarr** - Automated subtitle downloading
- **Tautulli** - Plex monitoring and statistics
- **FlareSolverr** - Cloudflare bypass for indexers
- **Portainer** - Optional Docker GUI

## Architecture

```
Internet → PIA VPN (Gluetun) → qBittorrent → Downloads
                                               ↓
Prowlarr ← Sonarr/Radarr → Import → Media → Plex → Users
             ↑                        ↓
         Overseerr              Bazarr
         (Requests)          (Subtitles)
```

## How It Works

1. **Users request** movies/shows in Overseerr
2. **Sonarr/Radarr searches** indexers (via Prowlarr) for content
3. **qBittorrent downloads** via VPN (kill switch enabled for safety)
4. **Files auto-import** into Plex library when complete
5. **Bazarr downloads** subtitles automatically
6. **Tautulli monitors** everything and provides stats

## Requirements

- Unraid 6.9+ (or any Linux with Docker)
- Docker and docker-compose
- Private Internet Access VPN subscription
- Plex account (Plex Pass for hardware transcoding)
- ~2GB RAM total for all containers
- Intel CPU with Quick Sync (or GPU with NVIDIA support)

## Setup

### Quick Start

```bash
# 1. Clone/download and enter directory
git clone <repo> plex-stack && cd plex-stack

# 2. Create required directories
mkdir -p config/{gluetun,qbittorrent,plex,sonarr,radarr,bazarr,prowlarr,overseerr,tautulli,flaresolverr,portainer}
mkdir -p downloads/{incomplete,complete/{movies,tv}}
mkdir -p media/{movies,tv,music}

# 3. Configure environment
cp .env.example .env
nano .env  # Fill in: PIA credentials, Plex claim token, etc.

# 4. Start services
docker-compose up -d

# 5. Verify VPN is working
docker exec qbittorrent curl -s ifconfig.me
```

### On Unraid

1. Update `.env` with Unraid paths (uncomment Unraid section)
2. Copy `.env.example` to `.env` and fill in values:
   - `PIA_USERNAME` and `PIA_PASSWORD` - Your PIA credentials
   - `PLEX_CLAIM` - Get from https://plex.tv/claim (expires in 4 minutes!)
   - `PLEX_ADVERTISE_IP=http://192.168.1.120:32400`
   - `TZ=America/Chicago` - Your timezone
3. Enable hardware transcoding: `chmod -R 777 /dev/dri`
4. Add to Unraid Go file to persist: `chmod -R 777 /dev/dri`
5. Run: `docker-compose up -d`

### Directory Structure

```
/mnt/user/
├── Media/          # Your media library
│   ├── Movies/
│   ├── TV/
│   └── Music/
├── Downloads/      # Download staging area
│   ├── incomplete/
│   └── complete/{movies,tv}/
└── appdata/        # Container configs
    ├── plex/
    ├── sonarr/
    ├── radarr/
    ├── qbittorrent/
    └── ... (other services)
```

## Service URLs

| Service | Port | URL |
|---------|------|-----|
| Plex | 32400 | http://192.168.1.120:32400/web |
| Overseerr | 5055 | http://192.168.1.120:5055 |
| Sonarr | 8989 | http://192.168.1.120:8989 |
| Radarr | 7878 | http://192.168.1.120:7878 |
| Prowlarr | 9696 | http://192.168.1.120:9696 |
| Bazarr | 6767 | http://192.168.1.120:6767 |
| Tautulli | 8181 | http://192.168.1.120:8181 |
| qBittorrent | 8080 | http://192.168.1.120:8080 |
| Portainer | 9000 | http://192.168.1.120:9000 |

## Configuration

Follow this order (services depend on each other):

### 1. qBittorrent
**URL:** http://192.168.1.120:8080 | **Default:** admin / adminadmin

1. Change password immediately
2. **Tools → Options → Downloads:**
   - Default Save Path: `/downloads/complete`
   - Keep incomplete: `/downloads/incomplete`
3. **Tools → Options → BitTorrent:** Enable DHT, PEX, LSD
4. Create categories:
   - `movies` → `/downloads/complete/movies`
   - `tv` → `/downloads/complete/tv`

### 2. Prowlarr (Indexer Manager)
**URL:** http://192.168.1.120:9696

1. **Settings → General → Security:** Enable authentication (Forms)
2. **Settings → Indexers → Add Indexer Proxy:**
   - Select FlareSolverr
   - Host: `http://flaresolverr:8191/`
3. **Indexers → Add Indexer:** Add 5-10 public trackers (1337x, YTS, EZTV, TorrentGalaxy, etc.)
4. **Settings → Apps:**
   - Add Sonarr: `http://sonarr:8989` (get API Key from Sonarr Settings)
   - Add Radarr: `http://radarr:7878` (get API Key from Radarr Settings)

### 3. Sonarr (TV Automation)
**URL:** http://192.168.1.120:8989

1. **Settings → General → Security:** Enable authentication
2. **Settings → Media Management → Root Folders:** Add `/tv`
3. **Settings → Download Clients → Add qBittorrent:**
   - Host: `gluetun` (NOT localhost!)
   - Port: `8080`
   - Category: `tv`
4. **Settings → Profiles:** Configure quality preferences (1080p, etc.)
5. Indexers should auto-sync from Prowlarr

### 4. Radarr (Movie Automation)
**URL:** http://192.168.1.120:7878

Same as Sonarr but:
- Root Folder: `/movies`
- Download Client category: `movies`

### 5. Bazarr (Subtitles)
**URL:** http://192.168.1.120:6767

1. **Settings → Languages:** Add your preferred languages
2. **Settings → Providers:** Add OpenSubtitles, Subscene, YIFY, etc.
3. **Settings → Sonarr:**
   - Address: `http://sonarr:8989`
   - API Key: (from Sonarr)
4. **Settings → Radarr:**
   - Address: `http://radarr:7878`
   - API Key: (from Radarr)

### 6. Overseerr (Request Interface)
**URL:** http://192.168.1.120:5055

1. Sign in with Plex account
2. **Settings → Plex:** Auto-detect should work, sync libraries
3. **Settings → Services → Radarr:**
   - Hostname: `radarr`
   - Port: `7878`
   - API Key: (from Radarr)
   - Root Folder: `/movies`
4. **Settings → Services → Sonarr:**
   - Hostname: `sonarr`
   - Port: `8989`
   - API Key: (from Sonarr)
   - Root Folder: `/tv`

### 7. Plex (Already Set Up!)
**URL:** http://192.168.1.120:32400/web

- **Settings → Transcoding:** Enable "Use hardware acceleration when available"
- **Scan libraries** once media is ready
- **Settings → Remote Access:** Enable for outside-network access (optional)

### 8. Tautulli (Monitoring)
**URL:** http://192.168.1.120:8181

- Plex should auto-detect
- **Settings → Notification Agents:** Configure Discord, email, etc. (optional)

## Testing the Workflow

Once configured, test end-to-end:

1. **Overseerr:** Request a movie or TV show
2. **Radarr/Sonarr:** Searches via Prowlarr indexers
3. **qBittorrent:** Downloads through VPN
4. **Import:** Files move to Plex folder automatically
5. **Plex:** Scans and adds to library
6. **Bazarr:** Downloads subtitles
7. **Watch!**

## VPN Protection (Important!)

All torrent traffic routes through Private Internet Access via Gluetun:
- qBittorrent uses `network_mode: service:gluetun`
- Kill switch enabled - qBit loses connectivity if VPN drops
- DNS leak protection enabled

### Verify VPN is Working

```bash
# Should return PIA IP (not your home IP!)
docker exec qbittorrent curl -s ifconfig.me

# Check Gluetun status
docker logs gluetun | grep "ip"

# Kill switch test
docker-compose stop gluetun
# qBittorrent should lose connectivity
docker-compose start gluetun
```

## Hardware Transcoding

Your Intel i7-4770K supports Quick Sync (Intel HD 4600):
- H.264 hardware encode/decode
- Requires Plex Pass
- `/dev/dri` already mapped in compose
- Reduces CPU usage significantly during playback

## Deployment to Remote Server

The `deploy.sh` script syncs local configuration to remote Unraid:

```bash
# Setup
cp deploy.env.example deploy.env
nano deploy.env  # Update UNRAID_HOST, UNRAID_PATH

# Deploy
./deploy.sh
```

The script will sync files (excluding `.env`, logs, examples) and optionally restart services.

## Maintenance

```bash
# View logs
docker-compose logs -f [service]

# Restart a service
docker-compose restart plex

# Update all images
docker-compose pull && docker-compose up -d

# Stop/start everything
docker-compose down
docker-compose up -d

# Check status
docker-compose ps
```

## Backup Important Data

Critical for backup:
- `/mnt/user/appdata/plex/` - Plex database and metadata
- `/mnt/user/appdata/sonarr/` - TV automation config
- `/mnt/user/appdata/radarr/` - Movie automation config

Media files (`/mnt/user/Media/`) don't need frequent backup if properly managed.

## Troubleshooting

**qBittorrent can't connect:**
- Ensure Gluetun is running: `docker-compose ps | grep gluetun`
- Check Gluetun logs: `docker logs gluetun`

**Sonarr/Radarr can't find qBittorrent:**
- Use hostname `gluetun` not `localhost` or `qbittorrent`
- Port: `8080`

**Plex no hardware transcoding:**
- Check permissions: `ls -la /dev/dri`
- Fix: `chmod -R 777 /dev/dri`
- Restart: `docker-compose restart plex`

**Services can't see media folders:**
- Check permissions: `ls -la /mnt/user/Media/`
- Fix: `chown -R 99:100 /mnt/user/Media/`

## Notes

- All services use LinuxServer.io images (except Plex: official, Gluetun: official)
- Plex uses `network_mode: host` for discovery
- All other services on Docker network
- PUID/PGID set to 99:100 (Unraid standard)
- Logging limited to 10MB per container

## License

Use freely. Community best practices setup as of 2026.

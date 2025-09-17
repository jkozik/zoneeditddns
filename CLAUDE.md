# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a ZoneEdit Dynamic DNS updater that automatically updates a DNS record when the public IP address changes. The system consists of bash scripts that check IP address changes, cache the current IP, log all activities, and update DNS records via ZoneEdit's API.

## Architecture

The system uses a simple but robust architecture:

- **IP Detection**: Uses multiple external services (icanhazip.com, ipecho.net, ident.me, OpenDNS) with fallback logic to determine the current public IP
- **Change Detection**: Compares current IP against cached value in `current_ip.cache` to detect changes
- **DNS Updates**: Uses ZoneEdit's dynamic DNS API with HTTP basic authentication (username + auth token)
- **Logging**: All activities are logged with timestamps to `ddns.log` with automatic rotation when logs exceed 1MB
- **Credentials**: Stored in `.env` file with three variables: `ZONEEDITUSER`, `ZONEDYNAUTHTOKEN`, `ZONEEDITHOST`

## Common Commands

### Test the DDNS script manually
```bash
./zoneedit-ddns.sh
```

### Install the hourly cron job
```bash
./install-cron.sh
```

### Check logs for activity and errors
```bash
tail -f ddns.log
```

### Verify cron job is installed
```bash
crontab -l
```

### Make scripts executable (if needed)
```bash
chmod +x zoneedit-ddns.sh install-cron.sh
```

## Key Implementation Details

- The `.env` file contains sensitive credentials and should not be committed to version control
- The main script loads environment variables dynamically and validates all required values
- IP validation uses regex to ensure returned values are valid IPv4 addresses
- Cron job runs every hour at minute 0 (0 * * * *)
- Log rotation preserves up to 10 previous log files (ddns.log.1 through ddns.log.10)
- The script uses `realpath` to ensure all file paths are absolute, making it cron-safe
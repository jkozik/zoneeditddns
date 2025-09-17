#!/bin/bash

# Install cron job for ZoneEdit Dynamic DNS updater

SCRIPT_DIR="$(dirname "$(realpath "$0")")"
DDNS_SCRIPT="$SCRIPT_DIR/zoneedit-ddns.sh"

# Make the DDNS script executable
chmod +x "$DDNS_SCRIPT"

# Create cron job entry (runs every hour at minute 0)
CRON_ENTRY="0 * * * * $DDNS_SCRIPT"

# Check if cron job already exists
if crontab -l 2>/dev/null | grep -q "$DDNS_SCRIPT"; then
    echo "Cron job for ZoneEdit DDNS already exists"
    exit 0
fi

# Add cron job
(crontab -l 2>/dev/null; echo "$CRON_ENTRY") | crontab -

echo "Cron job installed successfully!"
echo "The script will run every hour to check for IP changes"
echo ""
echo "To verify installation, run: crontab -l"
echo "To remove the cron job, run: crontab -e and delete the line containing: $DDNS_SCRIPT"
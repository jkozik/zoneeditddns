#!/bin/bash

# ZoneEdit Dynamic DNS Updater
# Updates ddns.jackkozik.net with current public IP address
# Logs changes and caches IP for comparison

SCRIPT_DIR="$(dirname "$(realpath "$0")")"
CACHE_FILE="$SCRIPT_DIR/current_ip.cache"
LOG_FILE="$SCRIPT_DIR/ddns.log"
ENV_FILE="$SCRIPT_DIR/.env"

# Function to log messages with timestamp
log_message() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

# Function to get current public IP
get_current_ip() {
    # Try multiple services in case one is down
    local ip
    ip=$(curl -s --max-time 10 http://icanhazip.com | tr -d '\n\r' 2>/dev/null) || \
    ip=$(curl -s --max-time 10 http://ipecho.net/plain | tr -d '\n\r' 2>/dev/null) || \
    ip=$(curl -s --max-time 10 http://ident.me | tr -d '\n\r' 2>/dev/null) || \
    ip=$(dig +short myip.opendns.com @resolver1.opendns.com 2>/dev/null)
    
    # Validate IP format
    if [[ $ip =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
        echo "$ip"
    else
        echo ""
    fi
}

# Function to get cached IP
get_cached_ip() {
    if [[ -f "$CACHE_FILE" ]]; then
        cat "$CACHE_FILE"
    else
        echo ""
    fi
}

# Function to cache current IP
cache_ip() {
    echo "$1" > "$CACHE_FILE"
}

# Function to rotate logs
rotate_logs() {
    if [[ -f "$LOG_FILE" ]] && [[ $(stat -f%z "$LOG_FILE" 2>/dev/null || stat -c%s "$LOG_FILE" 2>/dev/null) -gt 1048576 ]]; then
        # Rotate if log file is larger than 1MB
        for i in {9..1}; do
            if [[ -f "$LOG_FILE.$i" ]]; then
                mv "$LOG_FILE.$i" "$LOG_FILE.$((i+1))"
            fi
        done
        mv "$LOG_FILE" "$LOG_FILE.1"
        touch "$LOG_FILE"
    fi
}

# Function to load environment variables
load_env() {
    if [[ ! -f "$ENV_FILE" ]]; then
        log_message "ERROR: Environment file $ENV_FILE not found. Please create it with your credentials"
        return 1
    fi
    
    # Source the .env file
    source "$ENV_FILE"
    
    if [[ -z "$ZONEEDITUSER" ]] || [[ -z "$ZONEDYNAUTHTOKEN" ]] || [[ -z "$ZONEEDITHOST" ]]; then
        log_message "ERROR: ZONEEDITUSER, ZONEDYNAUTHTOKEN, and ZONEEDITHOST must be set in $ENV_FILE"
        return 1
    fi
    
    return 0
}

# Function to update DNS record via ZoneEdit
update_dns() {
    local new_ip="$1"
    
    # Load environment variables
    if ! load_env; then
        return 1
    fi
    
    # Update DNS record using the auth token method
    local response
    response=$(curl -s --max-time 30 \
        "https://dynamic.zoneedit.com/auth/dynamic.html?host=$ZONEEDITHOST&dnsto=$new_ip" \
        -u "$ZONEEDITUSER:$ZONEDYNAUTHTOKEN")
    
    if echo "$response" | grep -q "SUCCESS"; then
        log_message "SUCCESS: Updated $ZONEEDITHOST to $new_ip"
        cache_ip "$new_ip"
        return 0
    else
        log_message "ERROR: Failed to update DNS. Response: $response"
        return 1
    fi
}

# Main execution
main() {
    # Rotate logs if needed
    rotate_logs
    
    # Get current public IP
    current_ip=$(get_current_ip)
    
    if [[ -z "$current_ip" ]]; then
        log_message "ERROR: Unable to determine current public IP address"
        exit 1
    fi
    
    # Get cached IP
    cached_ip=$(get_cached_ip)
    
    # Compare IPs
    if [[ "$current_ip" != "$cached_ip" ]]; then
        log_message "IP address changed from '$cached_ip' to '$current_ip'"
        DATE=`/bin/date +%Y%m%d`
        TIME=`/bin/date +%H`

        #rsync -av -e "ssh -vv -i /home/jkozik/.ssh/linodeid_rsa -p 2200" ddns.log rsync@synology.kozik.net::NetBackup/linode51G
        rsync -av -e "ssh -i /home/jkozik/.ssh/linodeid_rsa -p 2200" $LOG_FILE rsync@synology.kozik.net::NetBackup/linode5/ddns.$DATE.$TIME.log
        
        # Update DNS record
        if update_dns "$current_ip"; then
            log_message "DNS update completed successfully"
        else
            log_message "DNS update failed"
            exit 1
        fi
    else
        log_message "IP address unchanged: $current_ip"
    fi
}

# Run main function
main "$@"

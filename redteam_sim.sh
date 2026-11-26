#!/usr/bin/env bash
set -u

HOSTS_BACKUP=""
SUFFIX=""
USERNAME=""
HIDDEN_DIR=""
HOME_TARGET=""
HOME_FILE=""
DROPPER_FILE=""

if [ "$EUID" -ne 0 ]; then
  printf 'ERROR: this script must be run as root.\n' >&2
  exit 1
fi

cleanup() {
  if [ -n "$DROPPER_FILE" ] && [ -f "$DROPPER_FILE" ]; then
    rm -f "$DROPPER_FILE" 2>/dev/null
  fi

  if [ -n "$HOME_FILE" ] && [ -f "$HOME_FILE" ]; then
    rm -f "$HOME_FILE" 2>/dev/null
  fi

  if [ -n "$HIDDEN_DIR" ] && [ -d "$HIDDEN_DIR" ]; then
    rm -rf "$HIDDEN_DIR" 2>/dev/null
  fi

  if [ -n "$USERNAME" ] && id -u "$USERNAME" >/dev/null 2>&1; then
    userdel -r "$USERNAME" 2>/dev/null
  fi

  if [ -n "$HOSTS_BACKUP" ] && [ -f "$HOSTS_BACKUP" ]; then
    cat "$HOSTS_BACKUP" > /etc/hosts 2>/dev/null
    rm -f "$HOSTS_BACKUP" 2>/dev/null
  fi

  printf 'DONE!\n'
}
trap cleanup EXIT

SUFFIX=$(dd if=/dev/urandom bs=3 count=1 2>/dev/null | od -An -tx1 2>/dev/null | tr -d ' \n' | cut -c1-6)
if [ -z "$SUFFIX" ]; then
  SUFFIX=$$_$(date +%s)
fi

USERNAME="svc_update_$SUFFIX"
HIDDEN_DIR="/etc/.sys_cache_$SUFFIX"

HOME_TARGET=$(getent passwd 2>/dev/null | awk -F: '$1 !~ /^svc_update_/ && $6 ~ /^\/home\// { print $6; exit }')
if [ -z "$HOME_TARGET" ]; then
  HOME_TARGET=$(ls -d /home/*/ 2>/dev/null | sed 's:/$::' | head -n1)
fi
if [ -z "$HOME_TARGET" ] || [ ! -d "$HOME_TARGET" ]; then
  HOME_TARGET="/home"
fi

HOME_FILE="$HOME_TARGET/.bashrc_backup.$SUFFIX"
DROPPER_FILE="$HIDDEN_DIR/systemd-journald"

HOSTS_BACKUP=$(mktemp /tmp/redteam_hosts.XXXXXX 2>/dev/null)
if [ -z "$HOSTS_BACKUP" ]; then
  HOSTS_BACKUP="/tmp/redteam_hosts.$$"
fi

if ! cp -p /etc/hosts "$HOSTS_BACKUP" 2>/dev/null; then
  rm -f "$HOSTS_BACKUP" 2>/dev/null
  HOSTS_BACKUP=""
fi

if [ -n "$HOSTS_BACKUP" ]; then
  chmod 600 "$HOSTS_BACKUP" 2>/dev/null
fi

if command -v logger >/dev/null 2>&1; then
  logger -t SYS_MAINT "maintenance window start id=$SUFFIX"
fi

if useradd -m -s /bin/bash "$USERNAME" 2>/dev/null; then
  usermod -aG sudo "$USERNAME" 2>/dev/null
fi

mkdir -p "$HIDDEN_DIR" 2>/dev/null

printf 'simulated maintenance cache\n' > "$HOME_FILE" 2>/dev/null
chmod 644 "$HOME_FILE" 2>/dev/null

printf 'simulated systemd-journald helper state\n' > "$DROPPER_FILE" 2>/dev/null

touch -r /etc/passwd "$HIDDEN_DIR" "$HOME_FILE" "$DROPPER_FILE" 2>/dev/null

sleep 2

rm -f "$DROPPER_FILE" 2>/dev/null

if [ -n "$HOSTS_BACKUP" ]; then
  if [ -s /etc/hosts ] && [ "$(tail -c 1 /etc/hosts 2>/dev/null | od -An -tx1 2>/dev/null | tr -d ' \n' | cut -c1-2)" != "0a" ]; then
    printf '\n' >> /etc/hosts 2>/dev/null
  fi
  printf '10.0.6.99 internal-update.local\n' >> /etc/hosts 2>/dev/null
fi

if command -v logger >/dev/null 2>&1; then
  logger -t SYS_MAINT "maintenance window end id=$SUFFIX"
fi

exit 0

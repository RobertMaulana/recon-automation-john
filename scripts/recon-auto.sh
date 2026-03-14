#!/bin/bash

set -u

INPUT_FILE="input/domains.txt"
OUTPUT_DIR="output"
LOG_DIR="logs"
ALL_SUBS="$OUTPUT_DIR/all-subdomains.txt"
LIVE_FILE="$OUTPUT_DIR/live.txt"
PROGRESS_LOG="$LOG_DIR/progress.log"
ERROR_LOG="$LOG_DIR/errors.log"

timestamp() {
  date "+%Y-%m-%d %H:%M:%S"
}

log_info() {
  echo "[$(timestamp)] [INFO] $1" | tee -a "$PROGRESS_LOG"
}

log_error() {
  echo "[$(timestamp)] [ERROR] $1" | tee -a "$ERROR_LOG" >&2
}

if [[ ! -f "$INPUT_FILE" ]]; then
  log_error "file input not found: $INPUT_FILE"
  exit 1
fi

mkdir -p "$OUTPUT_DIR" "$LOG_DIR"

: > "$ALL_SUBS"
: > "$LIVE_FILE"
: > "$PROGRESS_LOG"
: > "$ERROR_LOG"

log_info "recon starting..."

# loop every domain
while IFS= read -r domain || [[ -n "$domain" ]]; do
  # ignore empty row
  [[ -z "$domain" ]] && continue

  log_info "processing domain: $domain"

  subfinder -d "$domain" -silent 2>>"$ERROR_LOG" | anew "$ALL_SUBS" >>"$PROGRESS_LOG" 2>>"$ERROR_LOG"

  if [[ $? -ne 0 ]]; then
    log_error "fail to run subfinder/anew for domain: $domain"
    continue
  fi

  log_info "done subdomain: $domain"

done < "$INPUT_FILE"

UNIQUE_COUNT=$(wc -l < "$ALL_SUBS" 2>>"$ERROR_LOG")
log_info "total subdomain: $UNIQUE_COUNT"

log_info "checking live host with httpx"

httpx -l "$ALL_SUBS" -silent -title -status-code 2>>"$ERROR_LOG" | tee "$LIVE_FILE" >>"$PROGRESS_LOG"

if [[ $? -ne 0 ]]; then
  log_error "httpx failed"
  exit 1
fi

LIVE_COUNT=$(wc -l < "$LIVE_FILE" 2>>"$ERROR_LOG")
log_info "total live host: $LIVE_COUNT"
log_info "recon finish"
#!/bin/bash

set -euo pipefail

readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly RESET='\033[0m'

function print_warning() {
    echo -e "${YELLOW}[WARNING]${RESET} $1"
}

function print_info() {
    echo -e "${BLUE}[INFO]${RESET} $1"
}

function print_error() {
    echo -e "${RED}[ERROR]${RESET} $1"
}

function print_ok() {
    echo -e "${GREEN}[OK]${RESET} $1"
}

function print_debug() {
        echo -e "${CYAN}[DEBUG]${RESET} $1"
}

function format_info_title() {
    local TERMINAL_WIDTH
    TERMINAL_WIDTH=$(tput cols 2>/dev/null || echo 80)
    local MAX_WIDTH=120
    local WIDTH=$((TERMINAL_WIDTH > MAX_WIDTH ? MAX_WIDTH : TERMINAL_WIDTH))
    local STRING="$1"
    local STRING_LEN=${#STRING}
    local PADDING=$(( (WIDTH - STRING_LEN - 2) / 2 ))
    local TITLE_CHARS
    TITLE_CHARS=$(printf '%*s' "$PADDING" '' | tr ' ' '-')
    local ADD_NEWLINE=${2:-true}

    [[ "$ADD_NEWLINE" == "true" ]] && echo
    printf "%s %s %s\n" "$TITLE_CHARS" "$STRING" "$TITLE_CHARS"
    [[ "$ADD_NEWLINE" == "true" ]] && echo
    return 0
}

function format_header() {
    local TERMINAL_WIDTH
    TERMINAL_WIDTH=$(tput cols 2>/dev/null || echo 80)
    local MAX_WIDTH=120
    local WIDTH=$((TERMINAL_WIDTH > MAX_WIDTH ? MAX_WIDTH : TERMINAL_WIDTH))
    local STRING="$1"
    local DIVIDER
    DIVIDER=$(printf '%*s' "$WIDTH" '' | tr ' ' '=')
    echo
    echo "$DIVIDER"
    format_info_title "${STRING^^}" false
    echo "$DIVIDER"
    echo
}


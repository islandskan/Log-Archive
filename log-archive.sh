#!/bin/bash
# Archive logs on a set schedule by compressing them and storing them in a new directory

set -euo pipefail

readonly SCRIPT_NAME
SCRIPT_NAME=$(basename "$0")
SCRIPT_DIR=$(dirname "$(readlink -f "$0")")

if [[ -f "$SCRIPT_DIR/formattxt.sh" ]]; then
    # shellcheck disable=SC1091
    source "$SCRIPT_DIR/formattxt.sh"
else
    echo "Error formattxt.sh not found in $SCRIPT_DIR"
    exit 1
fi

BASE_DIRECTORY="/var/log/"
TEST_MODE=false

function cleanup() {
    if [[ "$TEST_MODE" == true ]] && [[ -d "${TARGET_PATH:-}" ]]; then
        print_debug "Cleaning up Test directory"
        rm -rf "$TARGET_PATH"
        print_debug "Test directory $TARGET_PATH removed"
    fi
}

trap 'cleanup' EXIT SIGINT SIGQUIT SIGTSTP

function is_root() {
if [[ $EUID -ne 0 ]]; then
        print_warning "Not running as root"
        print_info "Run with: 'sudo $SCRIPT_NAME'"
        exit 1
    fi
}

function run_test_mode() {
    TEST_MODE=true
    print_debug "Running in Test Mode"
}

function get_directory() {
    local dir_name="${1:-}"
    if [[ -z "$dir_name" ]]; then
        print_warning "No log directory provided!"
        print_info "Usage: sudo $SCRIPT_NAME <dir_name>"
        exit 1
    fi

    local cleaned_base_path="${BASE_DIRECTORY:1:(-1)}"
    local possible_path="${dir_name%/}"
    possible_path="${possible_path#/"${cleaned_base_path}"}"
    possible_path="${possible_path#"${cleaned_base_path}"}"
    possible_path="${possible_path#/}"

    local resolved_path
    resolved_path=$(realpath -m "/$cleaned_base_path/$possible_path")


    if [[ "$resolved_path" == "/$cleaned_base_path" ]]; then
        print_error "Archiving the entire $BASE_DIRECTORY is restricted."
        print_info "Specify a direct sub-directory of $BASE_DIRECTORY (eg., sudo $SCRIPT_NAME test/)"
        exit 1
    fi

    if [[ ! -d "$resolved_path" ]]; then
        if [[ "$TEST_MODE" == true ]]; then
            print_debug "Test Mode: Creating dummy directory $resolved_path"
            mkdir -p "$resolved_path"
        else 
            print_error "$resolved_path does not exist at $BASE_DIRECTORY"
            print_info "If you want to test the script, run: 'sudo $SCRIPT_NAME <dir_name> --test'"
            exit 1
        fi
    fi

    TARGET_PATH="$resolved_path"

    if [[ -z "$(ls -A "$TARGET_PATH")" ]]; then
        if [[ "$TEST_MODE" == true ]]; then
            for i in {1..10}; do
                local dummy_timestamp
                dummy_timestamp="${i}_$(date +'%Y%m%d_%H%M%S')"
                echo "Dummy log entry $dummy_timestamp" > "$resolved_path/test_log_$dummy_timestamp.log"
            done
            print_debug "Dummy logs generated at $resolved_path"
        else
            print_info "$TARGET_PATH is empty. Nothing to archive."
            exit 0
        fi
    fi
}

function compress_archive_logs() {
    TIME_STAMP=$(date +'%Y%m%d_%H%M%S')
    ARCHIVE_NAME="logs_archive_${TIME_STAMP}.tar.gz"
    TEMP_ARCHIVE="/tmp/$ARCHIVE_NAME"
    if tar -czf "$TEMP_ARCHIVE" -C "$TARGET_PATH" --exclude='archive' .; then
        print_ok "Compression successful: $ARCHIVE_NAME"
    else
        print_error "Compression failed"
        exit 1
    fi
}

function store_archive_logs() {
    local archive_destination="$TARGET_PATH/archive"
    if [[ ! -d "$archive_destination" ]]; then
        print_info "Creating archive directory at $archive_destination"
        mkdir -p "$archive_destination"
    fi

    if mv "/tmp/$ARCHIVE_NAME" "$archive_destination/"; then
        print_ok "Archive stored at: $archive_destination/$ARCHIVE_NAME"
    else 
        print_error "Failed to move $ARCHIVE_NAME to $archive_destination"
        exit 1
    fi
}

function apply_retention() {
    local days_to_keep=7
    local archive_destination="$TARGET_PATH/archive"

    if [[ -d "$archive_destination" ]]; then
        print_info "Cleaning up archives older than $days_to_keep days"
        find "$archive_destination" -type f -name "*.tar.gz" -mtime +$days_to_keep -delete

        print_ok "Retention policy applied"
    fi
}

function schedule_cron() {
    local script_path
    script_path=$(realpath "$0")
    local cron_job="0 0 * * 0 $script_path $TARGET_PATH >> /var/log/log-archive-history.log 2>&1"

    if crontab -l 2>/dev/null | grep -Fq "$cron_job"; then
        print_info "Schedule already exists for $TARGET_PATH"
    else
        (crontab -l 2>/dev/null; echo "$cron_job") | crontab -
        print_ok "Scheduled weekly archiving for $TARGET_PATH (Sundays at midnight)."
    fi
}

function usage() {
    local exit_code="${1:-0}"
    echo "Usage: $SCRIPT_NAME <dir_name> [OPTIONS]"
    echo ""
    echo "Arguments:"
    echo "dir_name          The name/path of the log directory in /var/log/ to archive"
    echo ""
    echo "Options:"
    echo "--test            Test the script with temporary dummy logs (auto cleans on exit)"
    echo "--schedule        Add a weekly cron job for the directory"
    echo "--help            Display this help message"
    exit "$exit_code"
}

function main() {
    is_root

    if [[ "${1:-}" == "--help" ]]; then
        usage 0
    fi

    local dir_input="${1:-}"

    if [[ -z "$dir_input" ]]; then
        print_error "Missing required directory name."
        usage 1
    fi

    local option="${2:-}"
    case "$option" in
        "")
            ;;
        "--test")
            run_test_mode
            ;;
        "--schedule")
            ;;
        "--help")
            usage 0
            ;;
        *)
            print_error "Unknown option: $option"
            usage 1
            ;;
    esac

    get_directory "$dir_input"
    compress_archive_logs
    store_archive_logs
    if [[ "$TEST_MODE" == false ]]; then
        apply_retention
        if [[ "$option" == "--schedule" ]]; then
            schedule_cron
        fi
    else
        print_debug "Skipping retention and scheduling in Test Mode"
    fi
}

main "$@"
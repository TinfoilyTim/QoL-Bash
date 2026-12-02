mega() {
    local remote_name="mega"
    local remote_dir="uploads"

    if [ "$#" -lt 1 ]; then
        echo "Usage: mega path/to/file | mega links" >&2
        return 1
    fi

    if [ "$1" = "links" ]; then
        local files=()
        mapfile -t files < <(rclone lsf --files-only "$remote_name:$remote_dir") || return $?

        if [ "${#files[@]}" -eq 0 ]; then
            echo "No uploaded files found in $remote_name:$remote_dir."
            return 0
        fi

        local f link
        for f in "${files[@]}"; do
            link=$(rclone link "$remote_name:$remote_dir/$f" 2>/dev/null | tail -n 1)
            if [ -n "$link" ]; then
                printf '%-35s %s\n' "$f" "$link"
            else
                printf '%-35s %s\n' "$f" "(no link)"
            fi
        done
        return 0
    fi

    local file="$1"
    if [ ! -f "$file" ]; then
        echo "Error: '$file' is not a regular file." >&2
        return 1
    fi

    local filename
    filename=$(basename "$file")
    local remote_path="$remote_name:$remote_dir/$filename"

    rclone copyto --progress "$file" "$remote_path" || return $?

    local link
    link=$(rclone link "$remote_path" | tail -n 1)
    if [ -z "$link" ]; then
        echo "Error: Failed to generate public link." >&2
        return 1
    fi

    if command -v wl-copy >/dev/null 2>&1; then
        printf '%s' "$link" | wl-copy
    elif command -v xclip >/dev/null 2>&1; then
        printf '%s' "$link" | xclip -selection clipboard
    elif command -v xsel >/dev/null 2>&1; then
        printf '%s' "$link" | xsel --clipboard --input
    else
        echo "Warning: Install wl-clipboard (Wayland) or xclip (X11) to copy automatically." >&2
    fi

    echo "$link"
}

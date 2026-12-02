function mega --description "Upload a file to MEGA with progress and copy its public link to the KDE clipboard"
    set -l remote_name "mega"
    set -l remote_dir "uploads"

    if test (count $argv) -lt 1
        echo "Usage: mega path/to/file | mega links" >&2
        return 1
    end

    if test "$argv[1]" = "links"
        set -l files (rclone lsf --files-only "$remote_name:$remote_dir")
        or return $status

        if test (count $files) -eq 0
            echo "No uploaded files found in $remote_name:$remote_dir."
            return 0
        end

        for f in $files
            set -l link (rclone link "$remote_name:$remote_dir/$f" 2>/dev/null | tail -n 1)
            if test -n "$link"
                printf '%-35s %s\n' "$f" "$link"
            else
                printf '%-35s (no link)\n' "$f"
            end
        end
        return 0
    end

    set -l file $argv[1]
    if not test -f "$file"
        echo "Error: '$file' is not a regular file." >&2
        return 1
    end

    set -l filename (basename "$file")
    set -l remote_path "$remote_name:$remote_dir/$filename"

    rclone copyto --progress "$file" "$remote_path"
    or return $status

    set -l link (rclone link "$remote_path" | tail -n 1)
    if test -z "$link"
        echo "Error: Failed to generate public link." >&2
        return 1
    end

    if command -q wl-copy
        printf '%s' "$link" | wl-copy
    else if command -q xclip
        printf '%s' "$link" | xclip -selection clipboard
    else if command -q xsel
        printf '%s' "$link" | xsel --clipboard --input
    else
        echo "Warning: Install wl-clipboard (Wayland) or xclip (X11) to copy automatically." >&2
    end

    echo "$link"
end

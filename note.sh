#!/bin/bash
VERSION=1.0.1
readonly NOTES_FILE="${SNAP_USER_DATA:-$HOME}/.my_notes.txt"
touch "$NOTES_FILE"

case "$1" in
    -v|--version)
        echo "Note version $VERSION"
        ;;
    -l|--list)
	if [ ! -s "$NOTES_FILE" ]; then
		echo "--- Notes ---"
		echo "             "
		echo "    empty    "
		echo "             "
	else
		echo "--- Notes ---"
		cat -n "$NOTES_FILE"
	fi
        ;;
    -d|--delete)
        if [[ -z "$2" ]]; then
            echo "Error: Enter the item number to delete."
        else
            total=$(wc -l < "$NOTES_FILE")
            if ! [[ "$2" =~ ^[0-9]+$ ]]; then
                echo "Error: '$2' is not a valid number."
            elif [[ "$2" -lt 1 || "$2" -gt "$total" ]]; then
                echo "Error: Invalid value. Note №$2 does not exist (total: $total)."
            else
                sed -i "${2}d" "$NOTES_FILE"
                echo "Note №$2 has been deleted."
            fi
        fi
        ;;
    -h|--help)
        echo "Usage: mynote [text]"
        echo "Arguments:"
        echo "  -v, --version  Show version"
        echo "  -l, --list     List all notes"
        echo "  -d, --delete N Delete note by number"
        echo "  -s, --search   Search notes"
        echo "  -t, --tag      Find notes by tag"
        echo "  -tg            Add tag when creating note"
        echo "  -e, --edit N   Edit note in editor"
        echo "  -r, --replace  Replace note text"
        ;;
    -s|--search)
        if [[ -z "$2" ]]; then
            echo "Error: Enter a search term."
        else
            echo "--- Search results for: '$2' ---"
            grep -in "$2" "$NOTES_FILE" | while IFS=: read -r num line; do
                echo "  $num: $line"
            done
            count=$(grep -ic "$2" "$NOTES_FILE")
            echo "Found: $count note(s)."
        fi
        ;;
    -t|--tag)
        if [[ -z "$2" ]]; then
            echo "Error: Enter a tag (e.g. work)."
        else
            tag="$2"
            [[ "$tag" != \#* ]] && tag="#$tag"
            echo "--- Notes tagged '$tag' ---"
            grep -in "$tag" "$NOTES_FILE" | while IFS=: read -r num line; do
                echo "  $num: $line"
            done
            count=$(grep -ic "$tag" "$NOTES_FILE")
            echo "Found: $count note(s)."
        fi
        ;;
    -e|--edit)
        if [[ -z "$2" ]]; then
            echo "Error: Enter the note number to edit."
        else
            total=$(wc -l < "$NOTES_FILE")
            if ! [[ "$2" =~ ^[0-9]+$ ]] || [[ "$2" -lt 1 || "$2" -gt "$total" ]]; then
                 echo "Error: Invalid note number."
            else
                line=$(sed -n "${2}p" "$NOTES_FILE")
                echo "Editing note №$2:"
                echo "  Current: $line"
                note_text=$(echo "$line" | sed 's/^[0-9-]* [0-9:]* - //')
                tmpfile=$(mktemp /tmp/note_XXXXXX)
		        trap 'rm -f "$tmpfile"' EXIT INT TERM
                echo "$note_text" > "$tmpfile"
                ${EDITOR:-vim} "$tmpfile"
                new_text=$(cat "$tmpfile" | tr -d '\n')
                new_line="$(date '+%Y-%m-%d %H:%M') - $new_text"
                new_line_escaped=$(printf '%s\n' "$new_line" | sed 's/[&/\|]/\\&/g')
                sed -i "${2}s|.*|$new_line_escaped|" "$NOTES_FILE"
                echo "Note №$2 has been updated."
            fi
        fi
        ;;
    -r|--replace)
        if [[ -z "$2" || -z "$3" ]]; then
            echo "Error: Usage: mynote -r <number> <new text>"
        else
            num="$2"
            total=$(wc -l < "$NOTES_FILE")
            if ! [[ "$num" =~ ^[0-9]+$ ]]; then
                echo "Error: '$num' is not a valid number."
            elif [[ "$num" -lt 1 || "$num" -gt "$total" ]]; then
                echo "Error: Note №$num does not exist (total: $total)."
            else
                shift 2
                new_text="$*"
                new_line="$(date '+%Y-%m-%d %H:%M') - $new_text"
                new_line_escaped=$(printf '%s\n' "$new_line" | sed 's/[&/\|]/\\&/g')
                sed -i "${num}s|.*|$new_line_escaped|" "$NOTES_FILE"
                echo "Note №$num has been replaced."
            fi
        fi
        ;;
    *)
        if [[ -z "$1" ]]; then
            echo "Try mynote -h, --help"
        else
            note_text=""
            tags=""
            while [[ $# -gt 0 ]]; do
                if [[ "$1" == "-tg" && -n "$2" ]]; then
                    tags="$tags #$2"
                    shift 2
                else
                    note_text="$note_text $1"
                    shift
                fi
            done
            note_text="${note_text## }"
            echo "$(date '+%Y-%m-%d %H:%M') - $note_text$tags" >> "$NOTES_FILE"
            echo "Your note has been saved."
        fi
        ;;
esac
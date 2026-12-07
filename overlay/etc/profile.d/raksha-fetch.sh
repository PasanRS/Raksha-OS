# Raksha OS — Sovereign Terminal Identity Fetch
# Runs once in interactive TTY shells (Bash/Zsh). Never fires in non-interactive shells or SCP/SSH commands.

case "$-" in
    *i*)
        if [ -t 1 ] && [ -z "${RAKSHA_FETCH_SHOWN:-}" ] && [ -z "${RAKSHA_NO_FETCH:-}" ]; then
            if command -v rakshafetch >/dev/null 2>&1; then
                export RAKSHA_FETCH_SHOWN=1
                rakshafetch
            fi
        fi
        ;;
esac

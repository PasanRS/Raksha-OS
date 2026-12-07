# Raksha OS — Environment Defaults
# Sourced by login shells (keep safe for both X11 and Wayland sessions)

export ASH_HOME=/var/lib/ash
export ASH_VERSION=5.2.0
export LLAMA_URL=http://127.0.0.1:8080/v1/chat/completions

# Ensure user local bins are on PATH
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$HOME/bin:/usr/local/bin:$PATH" ;;
esac

# Bedrock Linux (if present)
if [ -f /bedrock/etc/profile.d/bedrock.sh ]; then
    . /bedrock/etc/profile.d/bedrock.sh
fi

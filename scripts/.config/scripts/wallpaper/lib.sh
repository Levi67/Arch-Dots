# Shared by wallpaper-set, -save, -theme and -watch: paths, log file and logging.
# Set $tag before sourcing it.
cache="${XDG_CACHE_HOME:-$HOME/.cache}/wallpaper"
state="${XDG_STATE_HOME:-$HOME/.local/state}/wallpaper"
logfile="$state/wallpaper.log"
mkdir -p "$cache" "$state"

# stderr (-> journal / terminal) + log file
log()  { local lvl="$1"; shift; printf '%s [%s] [%-5s] %s\n' "$(date '+%F %T')" "${tag:-?}" "$lvl" "$*" | tee -a "$logfile" >&2; }
fail() { log ERROR "$*"; exit 1; }

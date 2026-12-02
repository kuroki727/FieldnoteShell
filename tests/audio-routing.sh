#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
sandbox=$(mktemp -d)
trap 'rm -rf -- "$sandbox"' EXIT
export FIELDNOTE_AUDIO_FIXTURE="$sandbox"
export PATH="$sandbox:$PATH"
printf hdmi > "$sandbox/profile"
cat > "$sandbox/pactl" <<'PACTl'
#!/usr/bin/env bash
set -euo pipefail
state=$FIELDNOTE_AUDIO_FIXTURE
case "$*" in
    '-f json list cards')
        jq -n --arg active "$(<"$state/profile")" '
            [{index: 430, name: "builtin", properties: {"object.id":"43"},
              active_profile: $active,
              profiles: {analog:{available:true}, hdmi:{available:true}, broken:{available:false}},
              ports: {"headphones":{availability:"yes", profiles:{analog:{},broken:{}}},
                      "unplugged":{availability:"no",profiles:["analog"]}}}]'
        ;;
    '-f json list sinks')
        if [[ $(<"$state/profile") == analog ]]; then
            printf '%s\n' '[{"name":"unrelated","properties":{"device.id":"99"},"ports":[{"name":"headphones"}]},
                            {"name":"wired","properties":{"device.id":"43"},"ports":[{"name":"headphones"}]}]'
        else
            printf '%s\n' '[]'
        fi
        ;;
    'set-card-profile builtin '*)
        printf '%s' "$3" > "$state/profile"
        ;;
    'set-sink-port wired headphones')
        [[ ! -e $state/fail ]]
        ;;
    'set-default-sink wired')
        printf '%s' "$2" > "$state/default"
        ;;
    *)
        printf 'Unexpected pactl arguments: %s\n' "$*" >&2
        exit 1
        ;;
esac
PACTl
chmod +x "$sandbox/pactl"

"$root/scripts/audio-routing" port sink builtin headphones analog
[[ $(<"$sandbox/profile") == analog && $(<"$sandbox/default") == wired ]]

printf hdmi > "$sandbox/profile"
touch "$sandbox/fail"
if "$root/scripts/audio-routing" port sink builtin headphones analog 2>"$sandbox/error"; then
    exit 1
fi
[[ $(<"$sandbox/profile") == hdmi ]]
grep -q 'Could not select the audio port' "$sandbox/error"

for port_and_profile in 'unplugged analog' 'headphones broken'; do
    read -r port profile <<<"$port_and_profile"
    if "$root/scripts/audio-routing" port sink builtin "$port" "$profile" 2>"$sandbox/error"; then
        exit 1
    fi
    [[ $(<"$sandbox/profile") == hdmi ]]
    grep -q 'no longer available' "$sandbox/error"
done
printf 'Wired port selection, unavailable devices and profile rollback passed.\n'

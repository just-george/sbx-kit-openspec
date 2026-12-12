# shellcheck shell=bash
# shellcheck disable=SC2034 # the variables ensure_* set are used by the scripts that source this file
# Pinned tools of the kit's checks and publishing, downloaded once per cache and verified by checksum. Source it; each
# ensure_<tool> sets a variable to the tool's path, or prints an error and returns non-zero.
#
# Needs: curl, sha256sum, tar.

TOOLS_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/openspec-mixin-tools"

TCK_VERSION=3.0.0-m.13
declare -A TCK_SHA256=(
  [amd64]=9aaf699a662e55c35a2930dd4778a7f4e2317b563d64cc9d21622e6bac6f744c
  [arm64]=5da07a878f6d9b24f54c21eb8e047185e378deb4680196750e2c80b5c675828e
)

REGCTL_VERSION=0.12.0
declare -A REGCTL_SHA256=(
  [amd64]=5d29de7d03b04b50e03d7504bf57430d0d0cb434ffa126989b09960f1b0180e4
  [arm64]=e9fff169d2e659241f04d385306d1c2bf057d2e0de607367c9f7506c9787014d
)

_tool_error() { echo "$*" >&2; return 1; }

# Prints amd64 or arm64 for the machine the tools run on.
_tool_arch() {
  case "$(uname -m)" in
    x86_64) echo amd64 ;;
    aarch64 | arm64) echo arm64 ;;
    *) _tool_error "unsupported architecture $(uname -m)" ;;
  esac
}

# _tool_fetch <dir> <name> <url> <sha256> [<member>]: installs <dir>/<name> unless it is there. The download is the
# binary itself, or a .tar.gz holding it as <member>.
_tool_fetch() {
  local dir=$1 name=$2 url=$3 sum=$4 member=${5:-} tmp bin
  [ -x "$dir/$name" ] && return 0
  tmp=$(mktemp -d) || return 1
  bin="$tmp/download"
  if ! curl -fsSL -o "$tmp/download" "$url"; then
    rm -rf "$tmp"; _tool_error "$name: download failed: $url"; return 1
  fi
  if ! echo "$sum  $tmp/download" | sha256sum -c --quiet - >/dev/null 2>&1; then
    rm -rf "$tmp"; _tool_error "$name: checksum mismatch: $url"; return 1
  fi
  if [ -n "$member" ]; then
    if ! tar -xzf "$tmp/download" -C "$tmp" "$member"; then
      rm -rf "$tmp"; _tool_error "$name: $member not found in $url"; return 1
    fi
    bin="$tmp/$member"
  fi
  # Installed under a temporary name first, so an interrupted run leaves no executable behind.
  if ! { mkdir -p "$dir" && install -m 0755 "$bin" "$dir/.$name.tmp" && mv "$dir/.$name.tmp" "$dir/$name"; }; then
    rm -rf "$tmp"; _tool_error "$name: cannot install into $dir"; return 1
  fi
  rm -rf "$tmp"
}

# Sets TCK to the path of the pinned kit-tck.
ensure_tck() {
  local arch
  arch=$(_tool_arch) || return 1
  _tool_fetch "$TOOLS_CACHE/kit-tck-$TCK_VERSION-$arch" kit-tck \
    "https://github.com/docker/sandbox-kit-spec/releases/download/v$TCK_VERSION/kit-tck_${TCK_VERSION}_linux_${arch}.tar.gz" \
    "${TCK_SHA256[$arch]}" kit-tck || return 1
  TCK="$TOOLS_CACHE/kit-tck-$TCK_VERSION-$arch/kit-tck"
}

# Sets REGCTL to the path of the pinned regctl.
ensure_regctl() {
  local arch
  arch=$(_tool_arch) || return 1
  _tool_fetch "$TOOLS_CACHE/regctl-$REGCTL_VERSION-$arch" regctl \
    "https://github.com/regclient/regclient/releases/download/v$REGCTL_VERSION/regctl-linux-$arch" \
    "${REGCTL_SHA256[$arch]}" || return 1
  REGCTL="$TOOLS_CACHE/regctl-$REGCTL_VERSION-$arch/regctl"
}

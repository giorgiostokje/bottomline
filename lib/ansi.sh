#!/usr/bin/env bash
# lib/ansi.sh — pure ANSI/RGB/segment primitives. No env-var reads. Mutates: _sc array.
#
# Functions: bg3, fg3, make_fg, hex_to_rgb, link, bl_clean, bl_clean_to, expand_bg,
#            seg, flush, add_seg
# Global state: declare -a _sc (accumulator for seg/flush)
# flush reads: R, B, SEP (must be set by caller)

bg3() { printf '\e[48;2;%d;%d;%dm' "$1" "$2" "$3"; }
fg3() { printf '\e[38;2;%d;%d;%dm' "$1" "$2" "$3"; }

hex_to_rgb() {
  local h="${1#'#'}"
  [[ ${#h} -ne 6 ]] && printf '128 128 128' && return
  printf '%d %d %d' "$((16#${h:0:2}))" "$((16#${h:2:2}))" "$((16#${h:4:2}))"
}

make_fg() { local r g b; read -r r g b <<< "$1"; fg3 "$r" "$g" "$b"; }

link() { printf '\e]8;;%s\e\\%s\e]8;;\e\\' "$1" "$2"; }

# bl_clean <text> [max_chars]
# Prints <text> safe to embed in a segment: a value read from a repository
# file, git, an API or the payload must not inject terminal escapes (ESC/CSI,
# OSC 8/52, BEL, CR). Tab and newline become a space; every other C0 control
# (0x00-0x1F) and DEL (0x7F) is removed; C1 controls (U+0080-U+009F) are
# removed in their UTF-8 form (C2 80-C2 9F) only, so multi-byte glyphs and
# non-ASCII names stay intact. Then caps the result at max_chars (default
# 128) with a trailing "…". Never apply it to icons or to the escapes that a
# helper adds itself.
# Lone bytes 0x80-0x9F (invalid UTF-8) are kept: removing them byte-wise
# would break multi-byte glyphs, and a UTF-8 terminal does not read them as C1.
bl_clean() {
  local _bl_clean_out
  bl_clean_to _bl_clean_out "$@"
  printf '%s' "$_bl_clean_out"
}

# bl_clean_to <var_name> <text> [max_chars]
# Same as bl_clean, but stores the result in <var_name> (no subshell).
bl_clean_to() {
  [[ "$1" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || return 1
  local _bl_var="$1" _bl_s="$2" _bl_max="${3:-128}"
  local _bl_lcset="${LC_ALL+x}" _bl_lc="${LC_ALL-}"
  local _bl_ws=$'\t\n' _bl_c2=$'\xc2' _bl_c1lo=$'\x80' _bl_c1hi=$'\x9f'
  # Byte-wise matching: in the C locale [[:print:]] is 0x20-0x7E and
  # [[:cntrl:]] is 0x00-0x1F plus 0x7F. Plain printable ASCII is the fast path.
  LC_ALL=C
  if [[ "$_bl_s" == *[![:print:]]* ]]; then
    _bl_s=${_bl_s//[$_bl_ws]/ }
    _bl_s=${_bl_s//[[:cntrl:]]/}
    _bl_s=${_bl_s//${_bl_c2}[${_bl_c1lo}-${_bl_c1hi}]/}
  fi
  if [[ -n "$_bl_lcset" ]]; then LC_ALL="$_bl_lc"; else unset LC_ALL; fi
  [[ "$_bl_max" =~ ^[0-9]+$ ]] || _bl_max=128
  if (( ${#_bl_s} > _bl_max )); then
    # Cut in the caller's locale (characters under UTF-8, bytes under C),
    # then drop a UTF-8 sequence that the cut left incomplete, so a C locale
    # never emits a partial character.
    _bl_s="${_bl_s:0:_bl_max}"
    local _bl_cl=$'\x80' _bl_ch=$'\xbf' _bl_l2=$'\xc0' _bl_l3=$'\xe0' _bl_l4=$'\xf0' _bl_lh=$'\xff'
    LC_ALL=C
    if [[ "$_bl_s" == *[$_bl_l2-$_bl_lh] ]]; then
      _bl_s="${_bl_s%?}"
    elif [[ "$_bl_s" == *[$_bl_l3-$_bl_lh][$_bl_cl-$_bl_ch] ]]; then
      _bl_s="${_bl_s%??}"
    elif [[ "$_bl_s" == *[$_bl_l4-$_bl_lh][$_bl_cl-$_bl_ch][$_bl_cl-$_bl_ch] ]]; then
      _bl_s="${_bl_s%???}"
    fi
    if [[ -n "$_bl_lcset" ]]; then LC_ALL="$_bl_lc"; else unset LC_ALL; fi
    _bl_s+="…"
  fi
  printf -v "$_bl_var" '%s' "$_bl_s"
}

expand_bg() {
  local cfg="$1" n_out="${2:-8}"
  local bg_type
  bg_type=$(printf '%s' "$cfg" | jq -r 'type' 2>/dev/null)

  case "$bg_type" in
    string)
      local hex; hex=$(printf '%s' "$cfg" | jq -r '.')
      printf '%s' "$hex" | awk -v n="$n_out" '{ h=$0; printf "["; for(i=0;i<n;i++){if(i)printf ","; printf "\"" h "\""} printf "]" }'
      ;;
    array)
      printf '%s' "$cfg" | jq -r '.[]' | awk -v n_out="$n_out" '
        function h2d(h,   i,c,v) {
          v = 0
          for (i = 1; i <= length(h); i++) {
            c = substr(h, i, 1)
            if      (c ~ /[0-9]/) v = v*16 + c+0
            else if (c ~ /[a-f]/) v = v*16 + index("abcdef",c)+9
            else if (c ~ /[A-F]/) v = v*16 + index("ABCDEF",c)+9
          }
          return v
        }
        { colors[NR-1] = $0 }
        END {
          k = NR
          if (k == 0) { printf "["; for(i=0;i<n_out;i++){if(i)printf ","; printf "\"#0F0F0F\""}; printf "]"; exit }
          if (k == 1) { printf "["; for(i=0;i<n_out;i++){if(i)printf ","; printf "\"" colors[0] "\""} ; printf "]"; exit }
          printf "["
          for (i = 0; i < n_out; i++) {
            if (i) printf ","
            t   = (n_out > 1) ? i / (n_out - 1.0) : 0
            pos = t * (k - 1)
            seg = int(pos); if (seg >= k-1) seg = k-2
            frac = pos - seg
            c1 = substr(colors[seg],   2)
            c2 = substr(colors[seg+1], 2)
            r = int(h2d(substr(c1,1,2)) + (h2d(substr(c2,1,2)) - h2d(substr(c1,1,2))) * frac + 0.5)
            g = int(h2d(substr(c1,3,2)) + (h2d(substr(c2,3,2)) - h2d(substr(c1,3,2))) * frac + 0.5)
            b = int(h2d(substr(c1,5,2)) + (h2d(substr(c2,5,2)) - h2d(substr(c1,5,2))) * frac + 0.5)
            printf "\"#%02X%02X%02X\"", r, g, b
          }
          printf "]"
        }
      '
      ;;
    *)
      awk -v n_out="$n_out" 'BEGIN { printf "["; for(i=0;i<n_out;i++){if(i)printf ","; printf "\"#0F0F0F\""} printf "]" }'
      ;;
  esac
}

declare -a _sc
seg()     { _sc+=("$1"); }
add_seg() { seg "$1"; }

flush() {
  local gradient_json="$1"
  local n=${#_sc[@]}
  (( n == 0 )) && return
  local expanded i hex r g b
  expanded=$(expand_bg "$gradient_json" "$n")
  declare -a fr fg fb
  for ((i=0; i<n; i++)); do
    hex=$(printf '%s' "$expanded" | jq -r ".[$i]" 2>/dev/null)
    [[ -z "$hex" ]] && hex='#0F0F0F'
    read -r fr[$i] fg[$i] fb[$i] <<< "$(hex_to_rgb "$hex")"
  done
  for ((i=0; i<n; i++)); do
    r=${fr[$i]} g=${fg[$i]} b=${fb[$i]}
    printf '%s' "$(bg3 "$r" "$g" "$b") ${B}${_sc[$i]}$(bg3 "$r" "$g" "$b") "
    if (( i + 1 < n )); then
      printf '%s' "$(fg3 "$r" "$g" "$b")$(bg3 "${fr[$((i+1))]}" "${fg[$((i+1))]}" "${fb[$((i+1))]}")${SEP}"
    else
      printf '%s' "${R}$(fg3 "$r" "$g" "$b")${SEP}${R}"
    fi
  done
}

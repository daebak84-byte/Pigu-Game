#!/usr/bin/env bash
# Only use on the owner's computer, with Android SDK Build Tools on PATH.
set -euo pipefail
umask 077
if [[ $# != 4 ]]; then
  echo 'Usage: bash sign-android.sh unsigned.apk /private/key.p12 alias first|previous.apk' >&2
  exit 2
fi
input=$1
store=$2
alias_name=$3
previous=$4
id=io.github.daebak84byte.pigustory.stable
[[ -s "$input" && -s "$store" ]]
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
inspect() {
  aapt dump badging "$1" > "$tmp/info"
  grep -Fq "package: name='$id' " "$tmp/info" || { echo 'Unexpected package' >&2; exit 1; }
  if grep -Eq 'application-debuggable|android.permission.INTERNET' "$tmp/info"; then exit 1; fi
  sed -n "s/^package: .*versionCode='\([0-9]*\)'.*/\1/p" "$tmp/info"
}
cert() {
  apksigner verify --print-certs "$1" > "$tmp/verify"
  awk '/Signer #1 certificate SHA-256 digest:/ {print $NF}' "$tmp/verify"
}
code=$(inspect "$input")
[[ "$code" =~ ^[0-9]+$ ]]
out="Yejun-$code.apk"
[[ ! -e "$out" ]] || { echo "Already exists: $out" >&2; exit 1; }
if [[ "$previous" != first ]]; then
  old=$(inspect "$previous")
  [[ "$old" =~ ^[0-9]+$ && "$code" -gt "$old" ]] || { echo 'Use a newer build' >&2; exit 1; }
  pin=$(cert "$previous")
  [[ "$pin" =~ ^[0-9a-fA-F]{64}$ ]]
fi
zipalign -c -P 16 4 "$input"
apksigner sign --ks "$store" --ks-key-alias "$alias_name" --out "$tmp/signed.apk" "$input"
digest=$(cert "$tmp/signed.apk")
[[ "$digest" =~ ^[0-9a-fA-F]{64}$ ]]
if [[ "$previous" != first && "$pin" != "$digest" ]]; then
  echo 'Signing certificate changed. No APK exported.' >&2
  exit 1
fi
[[ "$(inspect "$tmp/signed.apk")" == "$code" ]]
cp "$tmp/signed.apk" "$out"
echo "Verified $out ($id, $code) certificate SHA-256 $digest"

#!/usr/bin/env bash
# Record the demo GIFs of the README with VHS in Docker, each in a dark and
# a light version, into docs/demo.
#
# Usage: vhs.sh [NAME ...]
#   NAME  a tape in this directory, without .tape; all of them when none
#
# A tape holds no Output or Theme: for each theme, this writes a copy with
# them on top. The repository is mounted read-only at /enhancd, so the
# recording uses this checkout of enhancd. VHS writes MP4, and ffmpeg makes
# the GIF, as VHS's own GIF is unreliable with several containers at once.
set -euo pipefail

dir="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "${dir}/../.." && pwd)"
out="${root}/docs/demo"
image="enhancd-vhs"
jobs="${VHS_JOBS:-4}"
themes=("dark:Catppuccin Mocha" "light:Catppuccin Latte")

if ! docker info > /dev/null 2>&1; then
  echo "Docker is not running; start it and try again." >&2
  exit 1
fi

names=()
for name in "$@"; do
  if [[ ! -f "${dir}/${name}.tape" ]]; then
    echo "no tape named ${name} (looked for ${dir}/${name}.tape)" >&2
    exit 2
  fi
  names+=("${name}")
done
if [[ ${#names[@]} -eq 0 ]]; then
  for tape in "${dir}"/*.tape; do
    names+=("$(basename "${tape}" .tape)")
  done
fi

echo "Building the image ..."
docker build -q -t "${image}" "${dir}" > /dev/null

work="$(mktemp -d "${TMPDIR:-/tmp}/enhancd-vhs.XXXXXX")"
trap 'rm -rf "${work}"' EXIT
mkdir -p "${out}"

# One job per tape and theme: <name> or <name>-light
jobs_list=()
for name in "${names[@]}"; do
  for t in "${themes[@]}"; do
    kind="${t%%:*}" theme="${t#*:}"
    file="${name}"
    [[ ${kind} == dark ]] || file="${name}-${kind}"
    {
      echo "Output ${file}.mp4"
      echo "Set Theme \"${theme}\""
      cat "${dir}/${name}.tape"
    } > "${work}/${file}.tape"
    jobs_list+=("${file}")
  done
done

echo "Recording ${#jobs_list[@]} tape(s), ${jobs} at a time ..."
record() {
  docker run --rm --memory=2g --cpus=2 \
    -v "${root}":/enhancd:ro -v "${dir}":/data:ro -v "${work}":/work \
    -w /work "${image}" "$1.tape" > "${work}/$1.log" 2>&1
}
# Record $jobs at a time, in batches, as the bash of macOS has no wait -n.
# A tape that failed leaves no MP4.
running=0
for file in "${jobs_list[@]}"; do
  record "${file}" &
  running=$((running + 1))
  if [[ ${running} -ge ${jobs} ]]; then
    wait || true
    running=0
  fi
done
wait || true
failures=0
for file in "${jobs_list[@]}"; do
  if [[ -s "${work}/${file}.mp4" ]]; then
    echo "  ok ${file}"
  else
    echo "  failed ${file}" >&2
    cat "${work}/${file}.log" >&2
    failures=$((failures + 1))
  fi
done
if [[ ${failures} -gt 0 ]]; then
  exit 1
fi

echo "Converting MP4 to GIF ..."
for file in "${jobs_list[@]}"; do
  docker run --rm --entrypoint ffmpeg -v "${work}":/work "${image}" \
    -loglevel error -y -i "/work/${file}.mp4" \
    -vf "fps=12,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=5:diff_mode=rectangle" \
    "/work/${file}.gif"
  cp "${work}/${file}.gif" "${out}/${file}.gif"
  printf '  docs/demo/%s.gif (%s)\n' "${file}" "$(du -h "${out}/${file}.gif" | cut -f1)"
done

#!/bin/sh
# Dispatch a build without typing a commit.
#
# On 12 December a build was dispatched with a Sakhr commit typed from memory: a
# sha that does not exist, which the build would have discovered at checkout. A
# rule you have to remember is a rule that fails on the day you are tired, so the
# sha is read here from a checkout instead of accepted as an argument. There is no
# field to type into.
#
#   GH_TOKEN=... SAKHR_DIR=../Sakhr ci/dispatch-build.sh boots=sakhr stage_tag=stage-1.2.0-123
#
# Every argument is key=value and is passed through as a workflow input, except
# sakhr_ref, which is always computed. The AntarOS side is the branch that is
# checked out here, resolved to its commit.
set -eu

REPO=${REPO:-Antar-linux-os/AntarOS-}
BRANCH=${BRANCH:-$(git rev-parse --abbrev-ref HEAD)}
SAKHR_DIR=${SAKHR_DIR:-../Sakhr}
: "${GH_TOKEN:?set GH_TOKEN to a token that can dispatch workflows}"

ANTAROS_REF=$(git rev-parse "$BRANCH")
SAKHR_REF=$(git -C "$SAKHR_DIR" rev-parse HEAD)
echo "antaros_branch=$BRANCH antaros_ref=$ANTAROS_REF"
echo "sakhr_dir=$SAKHR_DIR sakhr_ref=$SAKHR_REF"
git -C "$SAKHR_DIR" log -1 --format='sakhr_commit=%h %s'

inputs=$(printf '%s\n' "$@" | jq -R 'select(length > 0) | split("=") | {(.[0]): (.[1:] | join("="))}' | jq -s 'add // {}')
inputs=$(printf '%s' "$inputs" | jq --arg r "$SAKHR_REF" '. + {sakhr_ref: $r}')

# A guest script that does not parse costs a build, a dispatch and a walk cycle and
# says nothing about the system: on 12 December a stray `esac` in the walk script
# killed a walk after the store window had already appeared. The script that runs
# inside the guest is the one we can see least and check least, so it is checked
# here, before anything is dispatched, rather than remembered.
checked=0
for f in antarlinux-kit/ci/antar-ci-* antarlinux-kit/ci/*.sh \
	antarlinux-kit/overlay/usr/local/bin/* antarlinux-kit/overlay-home/usr/local/bin/* \
	antarlinux-kit/overlay/etc/init.d/* antarlinux-kit/overlay-home/etc/init.d/*; do
	[ -f "$f" ] || continue
	case "$(head -c 2 "$f" 2>/dev/null)" in
	'#!') ;;
	*) continue ;;
	esac
	case "$(head -n 1 "$f")" in
	*sh) ;;
	*) continue ;;
	esac
	if ! sh -n "$f"; then
		echo "does not parse: $f" >&2
		echo "nothing was dispatched" >&2
		exit 1
	fi
	checked=$((checked + 1))
done
echo "guest scripts checked: $checked"

curl -fsS -X POST \
	-H "Authorization: Bearer $GH_TOKEN" \
	-H "Accept: application/vnd.github+json" \
	"https://api.github.com/repos/$REPO/actions/workflows/build.yml/dispatches" \
	-d "$(jq -n --arg ref "$BRANCH" --argjson inputs "$inputs" '{ref: $ref, inputs: $inputs}')" \
	&& echo "dispatched on $BRANCH with sakhr_ref=$SAKHR_REF"

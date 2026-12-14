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

# An input left out is not a neutral omission: the workflow fills it from its own
# defaults, and those defaults answer a different question. On 12 December a dispatch
# without edition and arch built the light 32-bit image, ran home's checks against it
# and failed on a service home carries and light does not - an artefact nobody asked
# for, from a command that looked complete. So the inputs that say what to build are
# required here, and a value outside the workflow's own choices is refused with the
# choices printed. Passing exactly what it is given is the dispatcher's job; refusing
# an incomplete set is what makes that safe on the day you are tired.
ARGS=$(printf '%s\n' "$@")
missing=
for k in edition arch boots; do
	printf '%s\n' "$ARGS" | grep -q "^$k=..*" || missing="$missing $k"
done
if [ -n "$missing" ]; then
	echo "missing inputs:$missing" >&2
	echo "the workflow's defaults would build an image nobody asked for; nothing was dispatched" >&2
	exit 1
fi
value_of() { printf '%s\n' "$ARGS" | sed -n "s/^$1=//p" | head -n 1; }
check_value() {   # $1 = input name, $2 = the workflow's choices
	_v=$(value_of "$1")
	case " $2 " in
	*" $_v "*) return 0 ;;
	esac
	echo "$1=$_v is not one of: $2" >&2
	echo "nothing was dispatched" >&2
	exit 1
}
check_value edition 'light home pro'
check_value arch 'x86 x86_64'
check_value boots 'capture all none sakhr alpine homesession'
# A walk boots an image that already exists, so the tag is what it builds nothing
# from; without it the job downloads a release called "" and stops at the download.
if [ "$(value_of boots)" = sakhr ] && [ -z "$(value_of stage_tag)" ]; then
	echo "boots=sakhr needs stage_tag=<the draft release holding the image>" >&2
	echo "nothing was dispatched" >&2
	exit 1
fi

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

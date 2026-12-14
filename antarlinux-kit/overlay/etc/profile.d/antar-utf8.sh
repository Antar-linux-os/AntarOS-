# A UTF-8 character set for every shell on the image.
#
# The live image came up with no LANG at all, so every program started from a
# terminal believed the terminal could not show UTF-8. The visible damage was
# the welcome logo drawn out of ordinary letters instead of block characters;
# the same wrong answer also reaches Arabic text, sorting and file names.
#
# Only the character set is set here, not the language: LANG=C.UTF-8 leaves the
# messages in English, as they were, and a person who picks Arabic in the
# installer still gets Arabic from their own setting, which wins over this.
[ -n "${LANG:-}" ] || LANG=C.UTF-8
[ -n "${LC_CTYPE:-}" ] || LC_CTYPE=C.UTF-8
export LANG LC_CTYPE

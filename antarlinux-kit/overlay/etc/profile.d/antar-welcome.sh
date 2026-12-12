# AntarLinuxOS: draw the welcome in an interactive terminal, once per window.
# A login shell started inside a window that already drew it stays quiet,
# because antar-terminal exports ANTAR_WELCOME_SHOWN before handing over.
case $- in
*i*) ;;
*) return 0 ;;
esac
[ -x /usr/local/bin/antar-welcome ] || return 0
/usr/local/bin/antar-welcome

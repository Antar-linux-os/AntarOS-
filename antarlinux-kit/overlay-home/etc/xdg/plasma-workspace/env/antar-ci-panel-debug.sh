# Only log full shell startup in QEMU capture builds.
if [ "$(cat /sys/class/dmi/id/product_name 2>/dev/null)" = AntarCI ]; then
    export QT_LOGGING_RULES="kde.plasmashell.debug=true;qt.qpa.wayland.warning=true"
fi

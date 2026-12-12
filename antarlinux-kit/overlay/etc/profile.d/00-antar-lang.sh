# AntarLinuxOS: العربية هي اللغة الأساسية.
# الإنجليزية والفرنسية والألمانية مثبّتة أيضاً.
export LANG=ar_EG.UTF-8
# LC_ALL is deliberately not set: it overrides every category, and this libc has no Arabic
# locale to give it, so naming one would turn a working LANG into a C fallback. The running
# session has LC_ALL absent and LANG set, and that is the shape that works.
# LANGUAGE تُجبر برامج GTK على استعمال الترجمة العربية حتى لو لم تعترف
# مكتبة النظام باسم اللغة. لإظهار الواجهة بالإنجليزية: ضع # أمام السطر التالي.
export LANGUAGE=ar

# Which desktop this is. GTK reads it to decide which desktop it is on and which settings to
# follow; without it a GTK application falls back to its own default theme and the desktop
# ends up with two looks - a styled Qt session and unstyled GTK applications. Qt reads it
# too, to pick its platform theme. It lives here because this file is what the display
# manager sources, so the session and its login shells get one answer.
export XDG_CURRENT_DESKTOP=LXQt

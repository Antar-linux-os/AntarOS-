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

# Where musl keeps its locale definitions. musl finds them through this variable and not
# through a compiled archive, and the package that ships it sets it in /etc/profile.d - a
# profile script the graphical session never reads. Without it setlocale cannot resolve the
# locale this file names, and the symptom is not a missing translation: gettext takes its
# language from LANGUAGE and the .mo files and works anyway, while everything that asks the C
# library - the text direction GTK uses, dates, collation - stays in C. That is why an Arabic
# window can come up in a left-to-right frame.
export MUSL_LOCPATH=/usr/share/i18n/locales/musl

# GTK4 asks for GL before it draws anything. On a machine without a GPU that request fails and
# the window never maps - celluloid did exactly that, intermittently, and opened every time
# with this set. One place, inherited by every GTK4 program, instead of a wrapper per app.
export GSK_RENDERER=${GSK_RENDERER:-cairo}

"""Report explicit evidence from each boot; absent observations cannot pass the gate."""
import re
from pathlib import Path

E = Path('evidence')


def text(name):
    p = E / name
    return p.read_text(errors='replace') if p.is_file() else ''


def marker(log, key):
    m = re.search(r'^' + re.escape(key) + r'=(PASS|FAIL|UNMEASURED) (.+)$', log, re.M)
    return (m[1], m[2]) if m else ('UNMEASURED', f'no {key} evidence line')


def frame(name):
    p = E / name
    if not p.is_file():
        return 'UNMEASURED', f'unmeasured: {p} missing'
    hdr = p.read_bytes().split(b'\n', 3)
    try:
        w, h = map(int, hdr[1].split())
        if hdr[0] != b'P6' or hdr[2] != b'255' or w <= 0 or h <= 0 or len(hdr[3]) != w*h*3:
            raise ValueError
    except (ValueError, IndexError):
        return 'UNMEASURED', f'{p} is not a complete RGB framebuffer capture'
    rgb = hdr[3]
    lit = sum(max(color) > 60 for color in zip(rgb[::3], rgb[1::3], rgb[2::3]))
    return ('PASS' if lit else 'FAIL'), f'{p} has {lit} bright pixels after guest identity check'


def main():
    host = text('host-verdicts.txt')
    serial = text('serial-installed.log')
    plain = text('serial-plain.log')
    rows = {'install_run': marker(host, 'install_run')}
    rows['plain_boot'] = (
        ('FAIL', 'original disk ran a CI probe without the DMI marker')
        if 'ANTAR_CI_GUEST_PROBE' in plain else
        ('PASS', 'original disk reached the login prompt without an observer')
        if 'login:' in plain else ('UNMEASURED', 'no login prompt captured from original disk')
    )
    rows['installed_greeter'] = marker(serial, 'HOME_GREETER')
    greeter_frame = frame('installed-greeter.ppm')
    if rows['installed_greeter'][0] == 'PASS' and greeter_frame[0] != 'PASS':
        rows['installed_greeter'] = (
            'UNMEASURED',
            rows['installed_greeter'][1] + '; but ' + greeter_frame[1])
    elif rows['installed_greeter'][0] == 'PASS':
        rows['installed_greeter'] = ('PASS', rows['installed_greeter'][1] + '; ' + greeter_frame[1])
    rows['installed_signin'] = marker(serial, 'HOME_SIGNIN')
    rows['installed_network'] = marker(serial, 'NET_INSTALLED')
    up = re.search(r'^ANTAR_CI_SAKHR_SESSION_UP (.+greeter=gone)$', serial, re.M)
    rows['installed_shell_up'] = ('PASS', up[1]) if up else (
        ('FAIL', 'credentials entered, but no Sakhr readiness marker was emitted')
        if rows['installed_signin'][0] == 'FAIL' else
        ('UNMEASURED', 'no Sakhr readiness marker after a verified sign-in attempt'))
    # Only present when the Super key did not open the menu: it says whether the
    # shell could open its own menu at all, which separates the key path from the
    # menu itself.
    repeat = re.search(
        r'^HOME_SUPER_REPEAT=(\d+) of (\d+) launches opened the menu(?: cycles_ran=(\d+) missed=(\d+))?',
        serial, re.M)
    if repeat:
        ran = int(repeat[3]) if repeat[3] is not None else int(repeat[2])
        missed = int(repeat[4]) if repeat[4] is not None else 0
        detail = f'{repeat[1]} of {repeat[2]} launches opened the menu with Super'
        if missed or ran < int(repeat[2]):
            # A launch that never happened is an unmeasured launch, not a pass.
            rows['installed_super_repeat'] = (
                'FAIL', detail + f'; only {ran} of {repeat[2]} launches actually ran')
        else:
            rows['installed_super_repeat'] = (
                'PASS' if repeat[1] == repeat[2] else 'FAIL', detail)
    ipc = re.search(r'^HOME_MENU_IPC=(PASS|FAIL) (.+)$', serial, re.M)
    if ipc:
        rows['installed_menu_key_path'] = (ipc[1], ipc[2])
    for key, tag in [('desktop', 'desktop_ready'), ('menu', 'menu_ready'), ('store', 'store_ready')]:
        state, reason = marker(serial, 'HOME_' + tag.upper())
        fs, evidence = frame(f'installed-{tag}.ppm')
        if not up or rows['installed_signin'][0] != 'PASS':
            state, reason = 'UNMEASURED', 'no signed-in session; ' + (evidence if fs == 'UNMEASURED' else 'frame ignored')
        elif state == 'PASS' and fs != 'PASS':
            state, reason = fs, evidence
        elif state == 'PASS':
            reason += '; ' + evidence
        elif fs == 'UNMEASURED':
            reason += '; ' + evidence
        rows['installed_' + key] = state, reason
    rows['roads'] = ('UNMEASURED', 'Ventoy/UEFI comparison is not part of the BIOS installed-session gate')
    report = ''.join(f'{key}={state} {why}\n' for key, (state, why) in rows.items())
    print(report, end='')
    (E / 'install-proof.txt').write_text(report)
    return int(any(state != 'PASS' for key, (state, _) in rows.items() if key != 'roads'))


if __name__ == '__main__':
    raise SystemExit(main())

"""Build an X4 Pro app project into a .xtapp in one step.

    python3 tools/build_app.py PROJECT [--out FILE.xtapp] [--shared cards,imgview] [--no-minify] [--no-pack]

PROJECT is a folder holding app/ (manifest.json, icon.png, src/main.lua and other src/*.lua, and
optionally data/*.txt|tsv|csv). The steps:

  1. copy PROJECT/app to PROJECT/build (a fresh copy every time; never edit build/)
  2. if PROJECT/prebuild.py exists, run it with the build folder as its argument (for apps that
     fill in generated data, or write index.lua themselves)
  3. unless build/index.lua now exists, bundle gamekit.lua + src/*.lua into build/index.lua
     (vendor bundle.py) and minify it: drop comment lines and indentation, so big apps fit the
     512 KB code section
  4. check: compile with real Lua 5.5 (lupa) and run lualint55, refusing a build that would crash
     on the device at launch
  5. pack with vendor xtpack.py to PROJECT/<Display Name> <version>.xtapp, for example NYT Games 0.2.4.xtapp (or --out)

Needs: pip install lupa cryptography pillow (lupa provides lupa.lua55).
"""
import argparse, json, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
VENDOR = os.path.join(os.path.dirname(HERE), 'vendor', 'touch-licorice-apps')
sys.path.insert(0, os.path.join(VENDOR, 'tools', 'gamekit'))
import bundle  # noqa: E402

CODE_LIMIT = 512 * 1024


def minify(path):
    t = open(path, encoding='latin-1').read()
    if '[[' in t or '[=[' in t:
        print('minify skipped: the code uses long strings or long comments')
        return len(t)
    t = re.sub(r'(?m)^[ \t]+', '', t)            # indentation
    t = re.sub(r'(?m)^--(?!\[).*\n', '', t)       # whole line comments
    t = re.sub(r'\n{2,}', '\n', t)                # blank lines
    open(path, 'w', encoding='latin-1').write(t)
    return len(t)


def int32_check(path):
    """The device's Lua has 32 bit integers (seen Dec 31 2026). Names code that needs more: string.pack sizes over 4
    bytes, shifts of 32 or more and whole numbers over 2147483647 that are not written in hexadecimal."""
    bad = []
    for n, l in enumerate(open(path, encoding='latin-1').read().split('\n'), 1):
        code = re.sub(r'--.*', '', l)
        if len(code) > 4000: continue                                   # generated data, not code
        if re.search(r"""['"][<>=!]?[^'"]*[iI]([5-9]|1[0-6])\b[^'"]*['"]""", code) and re.search('pack|rep', code): bad.append((n, 'pack size over 4 bytes', l))
        if re.search(r'(<<|>>)\s*(3[2-9]|[4-6][0-9])\b', code): bad.append((n, 'shift of 32 or more', l))
        for d in re.findall(r'(?<![\w.])\d{10,}(?![\w.])', re.sub(r"""'[^']*'|"[^"]*\"""", '', code)):
            if int(d) > 2147483647: bad.append((n, 'number over 2^31', l))
    for n, why, l in bad: print('32 BIT: index.lua:%d %s: %s' % (n, why, l.strip()[:110]))
    if bad: raise SystemExit('code that needs 64 bit integers does not run on the device')
    print('32 bit integers: ok')


def lua55_check(path):
    try:
        from lua32 import lua55          # the device's integer size
    except ImportError:
        print('WARNING: lupa.lua55 not installed, Lua 5.5 compile check skipped (pip install lupa)')
        return False
    src = open(path, encoding='latin-1').read()
    name = os.path.basename(path)
    err = lua55.LuaRuntime().eval('function(s, n) local f, e = load(s, "=" .. n) return e end')(src, name)
    if err:
        raise SystemExit('Lua 5.5 compile failed: ' + str(err))
    print('Lua 5.5 compile %s: ok' % name)
    int32_check(path)
    return True


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('project')
    ap.add_argument('--out')
    ap.add_argument('--shared', default='', help='comma list of vendor gamekit modules to include (cards, imgview, fsrs ...)')
    ap.add_argument('--no-minify', action='store_true')
    ap.add_argument('--no-pack', action='store_true')
    a = ap.parse_args()

    proj = os.path.abspath(a.project)
    app, build = os.path.join(proj, 'app'), os.path.join(proj, 'build')
    if not os.path.isfile(os.path.join(app, 'manifest.json')):
        raise SystemExit('expected %s/app/manifest.json' % proj)
    shutil.rmtree(build, ignore_errors=True)
    shutil.copytree(app, build)
    # every app can show its manifest version: require('version') returns it as a string
    mf0 = json.load(open(os.path.join(app, 'manifest.json')))
    if os.path.isdir(os.path.join(build, 'src')):
        open(os.path.join(build, 'src', 'version.lua'), 'w').write("return '%s'\n" % mf0.get('version', '?'))
    pre = os.path.join(proj, 'prebuild.py')
    if os.path.exists(pre):
        subprocess.run([sys.executable, pre, build], check=True)
    idx = os.path.join(build, 'index.lua')
    if os.path.exists(idx):
        n = os.path.getsize(idx)
        print('index.lua written by prebuild.py or kept as is, %d B' % n)
    else:
        if not os.path.isfile(os.path.join(build, 'src', 'main.lua')):
            raise SystemExit('expected app/src/main.lua or a prebuild.py that writes index.lua')
        shared = tuple(s for s in a.shared.split(',') if s)
        bundle.bundle(build, shared=shared)
        n = os.path.getsize(idx) if a.no_minify else minify(idx)
    print('index.lua %d B of %d (%.0f%%)' % (n, CODE_LIMIT, 100.0 * n / CODE_LIMIT))
    if n > CODE_LIMIT:
        raise SystemExit('index.lua is over the 512 KB code section: move text into data/ or trim')
    # Marginalia 0.4.0 (Dec 14 2026): a 1.06 MB data file showed nothing on the device; 972 KB worked
    ddir = os.path.join(build, 'data')
    if os.path.isdir(ddir):
        for f in sorted(os.listdir(ddir)):
            if os.path.getsize(os.path.join(ddir, f)) >= 1024 * 1024:
                raise SystemExit('data/%s is 1 MiB or more: the device read nothing from such a file; split it' % f)
    compiled = True
    for f in sorted(os.listdir(build)):
        if f.endswith('.lua'):
            compiled = lua55_check(os.path.join(build, f)) and compiled
    # the lint is a crude text scan (it also flags table fields such as { w = tonumber(w) }), so
    # it only blocks the build when the real Lua 5.5 compiler was not available to decide
    lint = subprocess.run([sys.executable, os.path.join(VENDOR, 'tools', 'lualint55.py'), idx], capture_output=True, text=True)
    if lint.returncode != 0:
        print((lint.stdout + lint.stderr).strip())
        if not compiled:
            raise SystemExit('lualint55 found code Lua 5.5 may reject')
        print('lualint55: warnings only, the Lua 5.5 compile passed')
    else:
        print('lualint55: ok')
    # icon style check (docs/icon-style.md): a warning, so older apps still build, but fix it when you touch the app
    chk = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'check_icon.py')
    mf0 = json.load(open(os.path.join(build, 'manifest.json')))
    ic = subprocess.run([sys.executable, chk, os.path.join(app, 'icon.png')], capture_output=True, text=True)
    if ic.returncode != 0:
        print('WARNING: icon.png does not follow docs/icon-style.md:')
        print(ic.stdout.strip())
        ready = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'icons', mf0['app_id'] + '.png')
        if os.path.exists(ready):
            print('         a conforming icon exists: cp %s %s' % (os.path.relpath(ready), os.path.join(app, 'icon.png')))
    else:
        print('icon style check: ok')
    if a.no_pack:
        return
    mf = json.load(open(os.path.join(build, 'manifest.json')))
    nice = re.sub(r'[^A-Za-z0-9 .]', '', str(mf.get('display_name') or mf['app_id'])).strip() or mf['app_id']
    out = os.path.abspath(a.out or os.path.join(proj, '%s %s.xtapp' % (nice, mf.get('version', ''))))
    r = subprocess.run([sys.executable, os.path.join(VENDOR, 'xtpack.py'), build, '-o', out], capture_output=True, text=True)
    print((r.stdout + r.stderr).strip())
    if r.returncode != 0 or not os.path.exists(out):
        raise SystemExit('xtpack failed')
    lost = [l.strip() for l in r.stdout.splitlines() if ': dropped ' in l]
    if lost:                                             # docs/device-notes.md, Package data section
        print('WARNING: lines of data were left out of the package:\n  ' + '\n  '.join(lost))
    print('built %s, version %s' % (out, mf.get('version')))


if __name__ == '__main__':
    main()

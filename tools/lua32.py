"""Lua 5.5 with 32 bit integers, as on the X4 Pro. The device proved it on Dec 31 2026: string.unpack('i8') stopped
Marginalia 0.9.0 with "8-byte integer does not fit into Lua Integer". The lupa from pip is 64 bit and hides such faults,
so the harness runs apps on this one.

    import lua32; lua55 = lua32.lua55       # the module, used like lupa.lua55
    python3 tools/lua32.py                  # build it now and print what it is

The first use downloads the lupa source and builds it with -DLUA_32BITS (about a minute; needs a C compiler) into
~/.cache/xteink-lua32. That switch also makes floats 32 bit, which is stricter than the device may be.
Set XT_LUA=64 to run on the normal lupa (to compare only, never as the last test)."""
import glob, importlib.util, os, shutil, subprocess, sys, tempfile

CACHE = os.path.join(os.path.expanduser('~'), '.cache', 'xteink-lua32')


def _find():
    tag = 'cpython-%d%d' % sys.version_info[:2]
    hits = [p for p in glob.glob(os.path.join(CACHE, '**', 'lua55*.*'), recursive=True) if p.endswith(('.so', '.pyd')) and (tag in p or 'cp%d%d' % sys.version_info[:2] in p)]
    return hits[0] if hits else None


def build():
    import lupa
    tmp = tempfile.mkdtemp(prefix='lua32_')
    subprocess.run([sys.executable, '-m', 'pip', 'download', '-q', '--no-deps', '--no-binary', ':all:', 'lupa==' + lupa.__version__, '-d', tmp], check=True)
    shutil.unpack_archive(glob.glob(os.path.join(tmp, 'lupa-*.tar.gz'))[0], tmp)
    src = [d for d in glob.glob(os.path.join(tmp, 'lupa-*')) if os.path.isdir(d)][0]
    for d in glob.glob(os.path.join(src, 'third-party', 'lua*')):
        if os.path.basename(d) != 'lua55': shutil.rmtree(d)
    env = dict(os.environ, CFLAGS=os.environ.get('CFLAGS', '') + ' -DLUA_32BITS=1')
    r = subprocess.run([sys.executable, 'setup.py', 'build_ext', '--use-bundle', '--no-luajit', '-b', CACHE], cwd=src, env=env, capture_output=True, text=True)
    shutil.rmtree(tmp, ignore_errors=True)
    if not _find(): raise RuntimeError('lua32 did not build:\n' + r.stderr[-1500:])


def load():
    if os.environ.get('XT_LUA') == '64':
        from lupa import lua55
        return lua55
    if not _find(): build()
    spec = importlib.util.spec_from_file_location('lupa.lua55', _find())
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    bits = m.LuaRuntime().eval("string.packsize('j') * 8")
    if bits != 32: raise RuntimeError('lua32 has %s bit integers' % bits)
    return m


lua55 = load()
if __name__ == '__main__':
    L = lua55.LuaRuntime()
    print(L.eval('_VERSION'), 'integers', L.eval("string.packsize('j') * 8"), 'bit, floats', L.eval("string.packsize('n') * 8"), 'bit, largest integer', L.eval('math.maxinteger'))

"""Move long story text out of the code section into the package data section.

Run with the build folder as its argument, after app/ is copied to build/ and before bundling.
In build/src/episodes*.lua every `text = '...'` and `t = '...'` string of 40 or more bytes
becomes a number, and the text goes to build/data/eptext.txt. On the device R.ep_tokens turns
the number back into text, reading that file once (ctx.package:open_text).

eptext.txt: one or more lines per text, "<id> <part>". Long texts are cut at spaces into parts
of at most 400 bytes (the device reader is used with max_line_bytes 512), and the parts are
joined again with single spaces. Part lengths vary, so the packer keeps the file line for line.
"""
import json, os, re, sys

FILES = ('episodes.lua', 'episodes_more.lua', 'episodes_arc.lua')
MIN = 40
PART = 400
ESC = {'n': '\n', 't': '\t', '\\': '\\', "'": "'", '"': '"'}


def read_str(src, i):
    """Parse the Lua short string starting at src[i] (a quote). Returns (value, index after it)."""
    q = src[i]
    out = []
    j = i + 1
    while True:
        c = src[j]
        if c == '\\':
            n = src[j + 1]
            if n not in ESC:
                raise SystemExit('prebuild: unhandled escape \\%s near %r' % (n, src[i:i + 60]))
            out.append(ESC[n]); j += 2; continue
        if c == q:
            return ''.join(out), j + 1
        if c == '\n':
            raise SystemExit('prebuild: unterminated string near %r' % src[i:i + 60])
        out.append(c); j += 1


def split_file(src, texts):
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if c == '-' and src.startswith('--', i):
            e = src.find('\n', i)
            e = n if e < 0 else e
            out.append(src[i:e]); i = e; continue
        if c in '\'"':
            val, e = read_str(src, i)
            head = ''.join(out[-12:]) if out else ''
            if len(val.encode('utf-8')) >= MIN and re.search(r'(?<![\w.])(text|t)\s*=\s*$', head):
                if '\n' in val:
                    raise SystemExit('prebuild: text with a line break: %r' % val[:60])
                texts.append(val)
                out.append(str(len(texts)))
            else:
                out.append(src[i:e])
            i = e; continue
        out.append(c); i += 1
    return ''.join(out)


def parts(s):
    res = []
    while len(s.encode('utf-8')) > PART:
        cut = s.rfind(' ', 0, PART)
        if cut <= 0:
            raise SystemExit('prebuild: no space to cut at in %r' % s[:60])
        res.append(s[:cut]); s = s[cut + 1:]
    res.append(s)
    return res


def main(build):
    src_dir = os.path.join(build, 'src')
    mp = os.path.join(src_dir, 'main.lua')
    version = json.load(open(os.path.join(build, 'manifest.json')))['version']
    code = open(mp, encoding='utf-8').read()
    open(mp, 'w', encoding='utf-8').write(code.replace('@VERSION@', version))
    texts = []
    for fn in FILES:
        p = os.path.join(src_dir, fn)
        if not os.path.exists(p):
            continue
        s = open(p, encoding='utf-8').read()
        open(p, 'w', encoding='utf-8').write(split_file(s, texts))
    if not texts:
        return
    lines = []
    for k, t in enumerate(texts, 1):
        for part in parts(t):
            lines.append('%d %s' % (k, part))
    os.makedirs(os.path.join(build, 'data'), exist_ok=True)
    open(os.path.join(build, 'data', 'eptext.txt'), 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
    total = sum(len(t.encode('utf-8')) for t in texts)
    print('prebuild: %d story texts, %d bytes, moved to data/eptext.txt (%d lines)' % (len(texts), total, len(lines)))


if __name__ == '__main__':
    main(sys.argv[1])

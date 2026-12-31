-- The Godfrey Gazette: a daily newspaper for the Xteink X4 Pro (XTOS Licorice, API 2.x, 480 x 800).
--
-- A scheduled Claude task publishes an edition to a public GitHub repo each morning. This app lists
-- the last 7 editions (editions/archive.json), shows the chosen edition's brief and sections, and
-- reads stories page by page. Everything fetched is cached with ctx.storage, so a story already
-- downloaded reads offline. Nothing is filled black except thin progress bars: large black areas
-- ghost on e-ink, and the host draws text black even when asked for white.
--
-- Host facts this file relies on (docs/firmware-notes.md): every ctx.* function is a method
-- (colon calls); g:text takes y at the TOP of the line box; the three system fonts are 20 / 24 / 30
-- px tall; a frame keeps about 1024 drawing commands; only GET and POST work on ctx.net; JSON is
-- parsed here (a small decoder below) so the app does not depend on ctx.json's array handling.

local W, H = 480, 792                        -- H is the layout height; the screen is 800 with TOP blank above
local TOP = 8                                -- blank pixels above every screen
local MX = 24
local BASE = 'https://raw.githubusercontent.com/jdfree3/x4-daily-paper/main/'
local UA = 'GodfreeGazette/0.1'
local VERSION = '0.5.2'
local LH = { small = 20, medium = 24, large = 30 }
local BODY_STEP = 28                       -- medium body text: 24 px line plus 4 px of leading
local BODY_BOTTOM = H - 70                 -- the reading area ends here (progress bar below)
local CAP_W = 58                           -- the boxed first letter of a story: 48 px and a gap
local EXTRA_LINES = 1                      -- the last page keeps one line for the source note; its buttons sit in the bottom strip
local FULL_EVERY = 6                       -- full e-ink refresh every N page turns

local MONTHS = { 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
                 'September', 'October', 'November', 'December' }

local S = {
  screen = 'home',
  archive = nil,        -- { editions = { {date, weekday, briefing, stories}, .. } } newest first
  date = nil,           -- the edition being read
  idx = nil,            -- that edition's index.json
  sec = 1,              -- section shown / being read
  art = 0,              -- article number inside the section
  cur = nil,            -- the article being read (decoded)
  L = nil,              -- its layout { lines, pages, head, meta, source, y0 }
  pg = 1,               -- page of the article
  lpage = 1,            -- page of a list screen
  sel = nil,            -- edition picked on the editions screen
  status = nil,
  pf = nil,             -- offline prefetch progress { done, total }
  hits = {},
  turns = 0,
  want = nil,           -- key of the article being waited for
  imgs = {},            -- decoded photos by cache name: { img, frame last drawn }
  pic_bad = {},                     -- photos that could not be fetched or decoded (tried again on Refresh)
  marks = {},                       -- decoded sun and moon
  frame = 0,
  dark = false,         -- photos drawn for dark mode (chosen by hand, apps cannot see the setting)
  failed = nil,
}

------------------------------------------------------------------ small helpers

local function fl(x) return math.floor(x) end
local function now_ms() local ok, t = pcall(function() return ctx.clock:millis() end); return ok and tonumber(t) or 0 end
local function refresh(full)
  pcall(function() if full then ctx:invalidate('full') else ctx:invalidate() end end)
end

local function font(name)
  local ok, f = pcall(function() return ctx.fonts[name] end)
  return ok and f or nil
end
local function tw(name, s)
  local f = font(name)
  if f then
    local ok, w = pcall(function() return f:measure(s) end)
    if ok and type(w) == 'number' then return w end
  end
  return #s * (name == 'small' and 9 or name == 'medium' and 11 or 14)
end

-- word wrap on ASCII spaces; a word wider than a line is cut by characters; maxlines truncates
local function wrap(s, name, maxw, maxlines)
  local out = {}
  for para in (tostring(s) .. '\n'):gmatch('([^\n]*)\n') do
    local line = ''
    for word in para:gmatch('[^ \t]+') do
      local w = word
      while tw(name, w) > maxw do
        local cut = #w
        while cut > 1 and tw(name, w:sub(1, cut)) > maxw do cut = cut - 1 end
        if line ~= '' then out[#out + 1] = line; line = '' end
        out[#out + 1] = w:sub(1, cut)
        w = w:sub(cut + 1)
        if w == '' then break end
      end
      if w ~= '' then
        local cand = line == '' and w or (line .. ' ' .. w)
        if line ~= '' and tw(name, cand) > maxw then out[#out + 1] = line; line = w else line = cand end
      end
    end
    out[#out + 1] = line
  end
  if maxlines and #out > maxlines then
    local last = out[maxlines]
    while #last > 1 and tw(name, last .. '...') > maxw do last = last:sub(1, -2) end
    local cut = {}
    for i = 1, maxlines - 1 do cut[i] = out[i] end
    cut[maxlines] = last .. '...'
    out = cut
  end
  return out
end

local function trim(s) return (tostring(s):gsub('^%s+', ''):gsub('%s+$', '')) end

local function first_sentences(s, n)
  local out, pos = {}, 1
  for _ = 1, n do
    local e = s:find('[%.%?!]%s', pos)
    if not e then out[#out + 1] = s:sub(pos); pos = #s + 1; break end
    out[#out + 1] = s:sub(pos, e)
    pos = e + 2
  end
  return trim(table.concat(out, ' '))
end

local function split_date(d)
  local y, m, dd = tostring(d):match('^(%d+)%-(%d+)%-(%d+)$')
  if not y then return nil end
  return tonumber(y), tonumber(m), tonumber(dd)
end
local function pretty(d, weekday)
  local y, m, dd = split_date(d)
  if not y or not MONTHS[m] then return tostring(d) end
  return (weekday and weekday ~= '' and (weekday .. ', ') or '') .. MONTHS[m] .. ' ' .. dd .. ', ' .. y
end
local function pretty_short(d, weekday)
  local y, m, dd = split_date(d)
  if not y or not MONTHS[m] then return tostring(d) end
  return (weekday and weekday ~= '' and (weekday:sub(1, 3) .. ', ') or '') .. MONTHS[m]:sub(1, 3) .. ' ' .. dd .. ', ' .. y
end
local function stories(n) return n .. (n == 1 and ' story' or ' stories') end

local function story_count(idx)
  local n = 0
  for _, s in ipairs(idx.sections or {}) do n = n + #(s.articles or {}) end
  return n
end

------------------------------------------------------------------ JSON (small, strict enough)

local function json_decode(s)
  local pos = 1
  local ESC = { ['"'] = '"', ['\\'] = '\\', ['/'] = '/', b = '\b', f = '\f', n = '\n', r = '\r', t = '\t' }
  local function ws() pos = s:find('[^ \t\r\n]', pos) or (#s + 1) end
  local parse
  local function str()
    local buf, i = {}, pos + 1
    while true do
      local j = s:find('["\\]', i)
      if not j then error('unterminated string') end
      buf[#buf + 1] = s:sub(i, j - 1)
      if s:sub(j, j) == '"' then pos = j + 1; return table.concat(buf) end
      local e = s:sub(j + 1, j + 1)
      if ESC[e] then buf[#buf + 1] = ESC[e]; i = j + 2
      elseif e == 'u' then
        local cp = tonumber(s:sub(j + 2, j + 5), 16)
        buf[#buf + 1] = (cp and cp < 128) and string.char(cp) or '?'
        i = j + 6
      else error('bad escape') end
    end
  end
  function parse()
    ws()
    local c = s:sub(pos, pos)
    if c == '{' then
      local t = {}
      pos = pos + 1; ws()
      if s:sub(pos, pos) == '}' then pos = pos + 1; return t end
      while true do
        ws()
        if s:sub(pos, pos) ~= '"' then error('object key expected') end
        local k = str()
        ws()
        if s:sub(pos, pos) ~= ':' then error('colon expected') end
        pos = pos + 1
        t[k] = parse()
        ws()
        local d = s:sub(pos, pos)
        pos = pos + 1
        if d == '}' then return t end
        if d ~= ',' then error('comma expected') end
      end
    elseif c == '[' then
      local t = {}
      pos = pos + 1; ws()
      if s:sub(pos, pos) == ']' then pos = pos + 1; return t end
      while true do
        t[#t + 1] = parse()
        ws()
        local d = s:sub(pos, pos)
        pos = pos + 1
        if d == ']' then return t end
        if d ~= ',' then error('comma expected') end
      end
    elseif c == '"' then return str()
    elseif s:sub(pos, pos + 3) == 'true' then pos = pos + 4; return true
    elseif s:sub(pos, pos + 4) == 'false' then pos = pos + 5; return false
    elseif s:sub(pos, pos + 3) == 'null' then pos = pos + 4; return nil
    else
      local num = s:match('^-?%d+%.?%d*[eE]?[+-]?%d*', pos)
      if not num or num == '' then error('unexpected character at ' .. pos) end
      pos = pos + #num
      return tonumber(num)
    end
  end
  local v = parse()
  return v
end

local function decode(body)
  local ok, v = pcall(json_decode, body)
  if ok and type(v) == 'table' then return v end
  return nil
end

------------------------------------------------------------------ storage (the offline cache)

local function key_of(date) return (tostring(date):gsub('%-', '_')) end
local function f_idx(date) return 'idx_' .. key_of(date) .. '.json' end
local function f_art(date, id) return 'art_' .. key_of(date) .. '_' .. (tostring(id):gsub('[^%w]', '_')) .. '.json' end

local function sread(name)
  local ok, s = pcall(function() return ctx.storage:read(name) end)
  return (ok and type(s) == 'string' and s ~= '') and s or nil
end
local function swrite(name, s) pcall(function() ctx.storage:write(name, s) end) end

local function clean_cache()
  if not S.archive then return end
  local keep = {}
  for _, e in ipairs(S.archive.editions or {}) do keep[key_of(e.date)] = true end
  local ok, names = pcall(function() return ctx.storage:list() end)
  if not ok or type(names) ~= 'table' then return end
  for _, n in pairs(names) do
    local name = type(n) == 'table' and (n.name or n[1]) or n
    if type(name) == 'string' then
      local k = name:match('^idx_(%d+_%d+_%d+)%.json$') or name:match('^art_(%d+_%d+_%d+)_') or name:match('^pic_(%d+_%d+_%d+)_')
      if k and not keep[k] then pcall(function() ctx.storage:remove(name) end) end
    end
  end
end

------------------------------------------------------------------ network (one request at a time)

local net = { queue = {}, inflight = nil }
local pump

local function keep_wifi() pcall(function() ctx.net:keep_wifi(5 * 60 * 1000) end) end

pump = function()
  if net.inflight and net.inflight.since and now_ms() - net.inflight.since > net.inflight.timeout + 10000 then
    net.inflight = nil                                  -- never answered
  end
  if net.inflight or #net.queue == 0 then return end
  local job = table.remove(net.queue, 1)
  net.inflight, job.since = job, now_ms()
  keep_wifi()
  local ok = pcall(function()
    ctx.net:request({ url = job.url, method = 'GET', headers = { ['User-Agent'] = UA }, timeout_ms = job.timeout },
      function(_, resp)
        if net.inflight ~= job then return end
        net.inflight = nil
        local code = type(resp) == 'table' and (tonumber(resp.status) or tonumber(resp.code)) or nil
        local body = type(resp) == 'table' and resp.body or nil
        if type(body) == 'string' and (not code or code < 400) then
          pcall(job.done, body)
        else
          pcall(job.done, nil, code and ('HTTP ' .. code) or 'no answer')
        end
        pump()
        if not job.quiet then refresh() end             -- photos redraw only when they are on screen
      end)
  end)
  if not ok then
    net.inflight = nil
    pcall(job.done, nil, 'could not ask')
    pump()
  end
end

-- priority jobs (what the reader is waiting for) go in front of the background prefetch
local function get(url, done, priority)
  local job = { url = url, done = done, timeout = 30000 }
  if priority then table.insert(net.queue, 1, job) else net.queue[#net.queue + 1] = job end
  pump()
end

------------------------------------------------------------------ masthead picture

local MAST_URL = BASE .. 'editions/masthead.jpg'
local function mast_image()
  if S.mast then return S.mast end
  if S.mast_tried then return nil end
  S.mast_tried = true
  local okc, caps = pcall(function() return ctx.capabilities end)
  if okc and type(caps) == 'table' and caps.image_decode == false then return nil end
  local bytes = sread('masthead.jpg')
  if not bytes or bytes:sub(1, 2) ~= '\255\216' then return nil end
  local ok, img = pcall(function() return ctx.image:decode(bytes) end)
  if ok and type(img) == 'table' or ok and type(img) == 'userdata' then S.mast = img end
  return S.mast
end
local function fetch_mast()
  if sread('masthead.jpg') then return end
  get(MAST_URL, function(body)
    if body and body:sub(1, 2) == '\255\216' then
      swrite('masthead.jpg', body)
      S.mast_tried = false
    end
  end, false)
end

------------------------------------------------------------------ light / dark mark

-- The sun or moon in the masthead filigree. The host cannot draw white, so each is a small grey JPEG
-- (28x22, black on white) that also covers the diamond printed in the masthead picture.
local MARK_JPEG = {
  sun = '\xff\xd8\xff\xe0\x00\x10\x4a\x46\x49\x46\x00\x01\x01\x00\x00\x01\x00\x01\x00\x00\xff\xdb\x00\x43\x00\x02\x01\x01\x01\x01\x01\x02\x01\x01\x01\x02\x02\x02\x02\x02\x04\x03\x02\x02\x02\x02\x05\x04\x04\x03\x04\x06\x05\x06\x06\x06\x05\x06\x06\x06\x07\x09\x08\x06\x07\x09\x07\x06\x06\x08\x0b\x08\x09\x0a\x0a\x0a\x0a\x0a\x06\x08\x0b\x0c\x0b\x0a\x0c\x09\x0a\x0a\x0a\xff\xc0\x00\x0b\x08\x00\x16\x00\x1c\x01\x01\x11\x00\xff\xc4\x00\x18\x00\x00\x03\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x07\x08\x09\x06\x0a\xff\xc4\x00\x27\x10\x00\x01\x04\x03\x00\x02\x02\x01\x04\x03\x00\x00\x00\x00\x00\x00\x03\x01\x02\x04\x06\x05\x07\x08\x09\x13\x11\x12\x14\x00\x15\x16\x17\x21\x24\x92\xff\xda\x00\x08\x01\x01\x00\x00\x3f\x00\xb5\x9d\xa1\x99\xeb\x8a\xe7\x2f\xdb\xec\x3c\x25\x53\xa7\xe7\xf6\xc4\x0c\x7b\x24\x53\xf0\x57\xc2\x15\x98\xcc\x89\x18\x61\xb8\xd1\x9e\xe1\x14\x2a\xd2\x92\x3a\x19\x81\x57\x14\x63\x43\xb8\x5e\xc7\xb0\x7f\x77\x22\x41\xe5\x07\xc8\x37\x12\xe0\xc1\xcd\xd0\x7b\x2b\xbb\xf1\xfc\xe3\xb6\x35\xee\xd0\xae\x6c\xab\x86\xb9\xad\x8a\x5d\xbb\x27\x8f\x24\x7c\x5b\xd3\x21\x59\x9a\x5c\x27\xf9\x8a\x29\x11\xf2\xef\x07\xe4\x95\xa8\x39\x20\x52\x2b\x02\x61\xbd\xe8\xd6\x43\x56\xf6\xde\xf6\xe8\xbe\xe2\x83\x40\xe7\x1d\x15\x5f\xb2\x73\x64\x5d\x7e\x5c\xae\x57\xa1\x41\x76\x8b\x2a\x06\x77\x2a\x59\x2f\x04\x68\x98\x35\x82\xe9\x03\x97\xf8\xe5\x89\x30\x12\x86\x55\x13\xd8\xe5\xfb\xb9\x42\xd1\xc6\x6e\x4d\x9f\xfd\x07\xfa\x3f\x4c\xf5\x8e\xcc\xda\x7a\xc6\xd9\xcf\x7d\xa1\xfd\x65\x58\xab\x58\x16\x5e\xc8\xa9\x7f\x5d\x40\xcd\x7f\x39\x81\xef\x88\xf4\x83\xf9\x52\x5e\xd2\x63\x3e\x04\x19\x42\xf7\x01\x1c\xef\xf7\x3e\xdf\x1f\x22\x6f\xcf\x26\x5e\x7b\x74\xa6\xfd\xa2\x79\x2e\xd9\xfb\xab\x6a\x64\x32\x16\x5a\xa6\xd3\xb8\x4b\xb2\x6a\xed\x92\x22\xca\x99\x86\xb2\xe0\x25\x0e\x3c\xc8\x0c\xc6\xe4\x0c\xc4\x1c\xc1\x44\x83\x32\x0c\x57\x20\x1c\xf1\x01\x46\xd1\x31\xca\xc6\x8d\x56\xd7\xf8\x34\xe0\x2f\x2a\xf4\xef\x0a\x98\x3d\x47\x86\xeb\xab\x07\x38\x5d\xa7\xee\x0c\xa5\x83\x0c\x3b\x4e\xb2\x4c\xf4\xfc\x35\x6f\xd2\xb1\x1f\x87\x2e\x2b\x34\x81\x6e\x3f\xdf\x90\x11\xb2\x2d\x51\x7c\xa2\xb4\xcd\x22\x2f\xda\x49\x51\x2a\xf6\xa7\xae\xde\xea\x1a\xb2\xb5\x53\xda\x5b\x17\xf9\x85\x9f\x17\x5f\x85\x12\xc7\x6d\xfd\xa0\x58\xff\x00\xde\xe7\x8c\x0c\x64\x89\xdf\x8a\x15\x51\xc6\xf7\x15\xaf\x2f\xa5\x8a\xad\x1f\xdf\xea\xd5\x54\x44\xfd\x67\xfa\xab\x9b\xe8\x9d\x81\xce\x37\x4e\x5f\xd9\xd9\x8b\x06\x3e\xbf\x7a\xaf\xc8\xc4\x65\xa6\xd5\xb3\x65\xc7\x4f\x10\x4a\xdf\x85\x51\x18\x6b\xff\x00\x43\x22\x3c\x25\x6f\xd8\x46\x19\x44\x42\x0d\xea\x87\x7c\xd9\xb2\x3e\x2e\x74\xd7\x1f\xf3\xe7\x04\xc6\xc7\xeb\x9a\x6e\x6b\xab\xe9\x1a\xf3\x29\x82\xc6\x62\x63\xc9\x1c\x8a\xec\xf5\x9c\xe9\xb1\x55\xd2\x86\x57\xfb\x4e\xf6\x21\x09\x29\x1c\x92\x5e\x47\x3c\x8a\x55\x79\x1e\xe7\x1f\xef\x7c\x09\xa6\xaf\x1d\xe7\x46\xf2\x30\x2b\x45\xc3\x09\xb0\xa9\x54\xf9\xd5\x53\x87\x05\x61\x50\xe3\x2c\x98\x69\x0a\x57\xb2\x16\x4e\x2b\x9a\xe4\x38\x81\x20\xc4\x94\x24\x1a\x89\x7d\xfe\xb7\x91\x4b\xe9\x0a\x0c\xe1\xfa\xff\xd9',
  moon = '\xff\xd8\xff\xe0\x00\x10\x4a\x46\x49\x46\x00\x01\x01\x00\x00\x01\x00\x01\x00\x00\xff\xdb\x00\x43\x00\x02\x01\x01\x01\x01\x01\x02\x01\x01\x01\x02\x02\x02\x02\x02\x04\x03\x02\x02\x02\x02\x05\x04\x04\x03\x04\x06\x05\x06\x06\x06\x05\x06\x06\x06\x07\x09\x08\x06\x07\x09\x07\x06\x06\x08\x0b\x08\x09\x0a\x0a\x0a\x0a\x0a\x06\x08\x0b\x0c\x0b\x0a\x0c\x09\x0a\x0a\x0a\xff\xc0\x00\x0b\x08\x00\x16\x00\x1c\x01\x01\x11\x00\xff\xc4\x00\x19\x00\x01\x00\x02\x03\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x09\x00\x08\x06\x07\x0a\xff\xc4\x00\x25\x10\x00\x01\x04\x02\x01\x04\x03\x01\x01\x01\x00\x00\x00\x00\x00\x00\x03\x01\x02\x04\x05\x06\x07\x08\x09\x0a\x12\x13\x00\x11\x14\x15\x17\x72\xff\xda\x00\x08\x01\x01\x00\x00\x3f\x00\x5f\x7a\x9d\x75\x0b\xd5\x9d\x2f\xb8\x6d\x94\x72\xe7\x69\x56\x7f\x5f\xf9\x1e\x98\x78\xe6\x2c\x1b\x50\x44\x93\x90\x5a\xc8\x7f\x84\x78\x41\x79\x97\xfe\xcc\x57\x31\xa5\x78\xe3\xc7\x90\x66\x88\xbe\xa5\x62\xd4\xfe\xdc\x7e\x76\x73\x6b\xaa\x7e\xbd\xd9\x3c\xe6\xe5\x2e\xef\xaf\x15\x20\xb3\x05\xc4\x31\x9d\x3f\x89\x61\xf1\x21\x53\x53\x92\x34\x0a\xe9\x27\xb1\x49\x65\x43\x58\x48\x29\x56\x4b\x5a\xd1\x92\x4a\x8c\x6a\xb2\x17\xe9\xe8\x40\xb6\x32\x5f\xf2\x7c\x20\x7b\xd1\xb0\xad\xa7\x92\xf4\xca\xc2\xb2\x3c\x4e\x17\xeb\xc6\x31\xdd\xc1\x06\x66\x5a\x18\xf4\x07\x90\x68\x9e\xca\xf9\xf1\xa2\xcd\x7c\xa6\x15\x07\x12\x33\x4a\x75\x8e\xf6\x90\x4e\xf6\x9a\x6c\x54\x69\x44\xac\xf5\x9c\xf0\xed\x86\xeb\xa7\xa6\xba\x68\x58\xe6\x5c\x5a\xe6\x45\xf5\x85\x56\xad\xcc\xec\x12\xfa\x97\x26\x85\x56\xb2\xc7\x8e\xdc\xb2\x3f\xaa\x42\x9c\x11\x80\xf9\x67\x14\xb0\x86\x28\xd1\xcc\x52\x20\x49\x10\x5f\x41\x46\x9c\xe6\x1f\x41\xc0\xea\xb7\xd3\x2a\xc6\xe2\xa3\x19\xc6\x79\xfd\xa7\xef\xed\xef\xf2\x0a\xea\x4a\x4a\x4c\x5b\x61\x57\xdb\x4f\x9d\x3e\x74\xc0\xc3\x8c\x11\x46\x86\x52\x99\xfe\x46\x38\xd1\xce\x46\x78\x8d\xaa\xe2\x11\x58\x36\x3d\xed\xdf\xff\x00\x30\xfd\xfd\xa0\x74\xd7\x29\x74\xd6\x43\xc7\xce\x41\xeb\xda\xfc\xab\x0d\xca\xab\xd6\x15\xed\x15\x9b\x15\x47\x20\x7f\x68\xe6\xb9\x1c\xd5\x47\x88\xac\x7b\x58\x41\x98\x6e\x69\x04\x41\xb0\x83\x73\x1e\xc6\xb9\x03\x1e\x48\x76\x43\x7b\x73\xb8\x76\x1c\x43\xe7\x07\xe7\xc6\x25\xe4\x10\x43\x61\x51\xb2\x31\xdf\x74\xfa\xaa\xa5\x12\x24\xc9\x43\x99\x09\x58\x3b\x09\x28\x54\x57\x0a\x32\xc7\x88\xc7\x34\x9e\x0e\x90\xd5\x1f\x99\x2e\xff\x00\x46\x4e\xdb\xce\x38\xf4\x98\xce\xed\xb7\xbe\x4d\xb1\xff\x00\xd6\x76\x69\xfc\xe2\xe3\x79\x6d\x8e\x32\xda\xd0\xe3\x70\x1e\x24\x61\x59\x0e\x2f\xe8\x91\xe3\x24\xbe\x44\x69\x25\x29\x15\xca\x17\x20\x46\xd1\x35\xf2\x3f\x42\x3f\xf3\xff\xd9',
}
local function mark_image()
  local k = S.dark and 'moon' or 'sun'
  if S.marks[k] == nil then
    local ok, img = pcall(function() return ctx.image:decode(MARK_JPEG[k]) end)
    S.marks[k] = ok and (type(img) == 'table' or type(img) == 'userdata') and img or false
  end
  return S.marks[k] or nil
end

------------------------------------------------------------------ headline capitals

local SMALL_WORDS = { a=1, an=1, the=1, ['and']=1, but=1, ['or']=1, ['for']=1, nor=1, on=1, at=1, to=1, by=1, of=1,
  ['in']=1, up=1, as=1, vs=1, via=1, per=1, off=1, out=1, so=1, yet=1, from=1, with=1, into=1, over=1 }
-- headline style capitalisation: small words stay lower case, except first, last and after a colon
local function title_case(str)
  local words = {}
  for w in tostring(str):gmatch('%S+') do words[#words + 1] = w end
  for i, w in ipairs(words) do
    local core = w:gsub('^[%p]+', ''):gsub('[%p]+$', ''):lower()
    local prev = words[i - 1]
    local force = i == 1 or i == #words or (prev and prev:sub(-1) == ':')
    if w:find('%u', 2) or w:find('%d') then
      -- keep names like OpenAI, iPhone, X4 or $1,000 as written
    elseif SMALL_WORDS[core] and not force then
      words[i] = w:lower()
    else
      words[i] = w:gsub('^([%p]*)(%l)', function(pre, c) return pre .. c:upper() end)
        :gsub('%-(%l)', function(c) return '-' .. c:upper() end)
    end
  end
  return table.concat(words, ' ')
end

------------------------------------------------------------------ photos

-- index.json carries picture = { file, w, h, credit } on stories and sections that have a photo. The
-- files are plain grey JPEGs at the size they are drawn; the firmware dithers them.

local layout_article                                    -- defined below

local function pic_name(date, file)
  return 'pic_' .. key_of(date) .. '_' .. (tostring(file):gsub('^p/', ''):gsub('[^%w%.]', '_'))
end
-- the photo entry when it is usable, else nil
local function pic_of(t)
  local p = t and t.picture
  if type(p) ~= 'table' or type(p.file) ~= 'string' or not S.date then return nil end
  if not tonumber(p.w) or not tonumber(p.h) or p.w > W or p.h > 300 then return nil end
  local okc, caps = pcall(function() return ctx.capabilities end)
  if okc and type(caps) == 'table' and caps.image_decode == false then return nil end
  if S.pic_bad[pic_name(S.date, p.file)] then return nil end
  return p
end

local function pic_failed(name)
  S.pic_bad[name] = true
  if S.screen == 'read' and S.cur and S.L and S.L.pic_name == name then
    S.L = layout_article(S.cur)                         -- the text moves up into the empty space
    S.pg = math.min(S.pg, #S.L.pages)
  end
end

local function queue_pic(date, file, first)
  local name = pic_name(date, file)
  if net.inflight and net.inflight.pic == name then return end
  for i, job in ipairs(net.queue) do
    if job.pic == name then
      if first and i > 1 then table.insert(net.queue, 1, table.remove(net.queue, i)) end
      return
    end
  end
  local job = { url = BASE .. 'editions/archive/' .. date .. '/' .. file, timeout = 30000, pic = name, quiet = true }
  job.done = function(body)
    if body and body:sub(1, 2) == '\255\216' then swrite(name, body) end
    if not sread(name) then pic_failed(name) end
    if S.pic_shown == name then refresh() end
  end
  if first then table.insert(net.queue, 1, job) else net.queue[#net.queue + 1] = job end
  pump()
end

-- section banners first, then the story photos, behind everything already waiting
local function prefetch_pics()
  local date = S.date
  if not S.idx or not date then return end
  local function add(t)
    local p = pic_of(t)
    if p and not sread(pic_name(date, p.file)) then queue_pic(date, p.file, false) end
  end
  for _, sec in ipairs(S.idx.sections or {}) do add(sec) end
  for _, sec in ipairs(S.idx.sections or {}) do
    for _, a in ipairs(sec.articles or {}) do add(a) end
  end
end

-- Dark mode flips the finished screen and the host gives apps no way to see it (Dark Probe, firmware
-- 26120501), so the reader picks the mode here. { invert = true } makes the host draw a negative,
-- which the flip turns back into the photo.
local function set_dark(on)
  S.dark = on
  swrite('photo_mode.txt', on and 'dark' or 'light')
  refresh()
end

-- draws the photo in its frame; until it has arrived the frame stands empty and the photo is fetched first
local function draw_pic(g, p, y)
  local x, name = fl((W - p.w) / 2), pic_name(S.date, p.file)
  S.pic_box = { x = x, y = y + TOP, w = p.w, h = p.h }
  S.pic_shown = name
  local e = S.imgs[name]
  if not e then
    local bytes = sread(name)
    if bytes then
      local ok, img = pcall(function() return ctx.image:decode(bytes) end)
      if ok and (type(img) == 'table' or type(img) == 'userdata') then
        e = { img = img }; S.imgs[name] = e
      else
        pcall(function() ctx.storage:remove(name) end)
        pic_failed(name); refresh()
      end
    else
      queue_pic(S.date, p.file, true)
    end
  end
  if e then e.frame = S.frame; g:image(e.img, x, y, { w = p.w, h = p.h, invert = S.dark or nil }) end
  g:rect(x, y, p.w, p.h, { line_width = 1 })
end

-- only photos drawn in the last frame stay decoded (the host allows 8 images at once)
local function sweep_pics(all)
  for name, e in pairs(S.imgs) do
    if all or e.frame ~= S.frame then
      S.imgs[name] = nil
      pcall(function() e.img:release() end)
    end
  end
end

------------------------------------------------------------------ data flow

local function find_entry(date)
  for _, e in ipairs((S.archive and S.archive.editions) or {}) do
    if e.date == date then return e end
  end
  return nil
end

local function art_meta(si, ai)
  local sec = S.idx and S.idx.sections and S.idx.sections[si]
  return sec and sec.articles and sec.articles[ai] or nil
end

local function prefetch()
  if not S.idx or not S.date then return end
  local date, missing = S.date, {}
  for _, sec in ipairs(S.idx.sections or {}) do
    for _, a in ipairs(sec.articles or {}) do
      if not sread(f_art(date, a.id)) then missing[#missing + 1] = a end
    end
  end
  S.pf = { done = 0, total = #missing }
  for _, a in ipairs(missing) do
    get(BASE .. 'editions/archive/' .. date .. '/a/' .. a.id .. '.json', function(body)
      if S.pf then S.pf.done = S.pf.done + 1 end
      if body and decode(body) then swrite(f_art(date, a.id), body) end
      if S.pf and S.pf.done >= S.pf.total then S.pf = nil; S.status = nil end
    end, false)
  end
  prefetch_pics()
end

local function open_edition(date, force)
  S.date, S.idx = date, nil
  S.pic_bad = {}
  S.sec = 1
  local cached = (not force) and sread(f_idx(date)) or nil
  local idx = cached and decode(cached) or nil
  if idx and idx.sections then
    S.idx = idx; refresh(true)
    -- the cached copy is shown at once; quietly re-check it so edits to the edition reach the device
    get(BASE .. 'editions/archive/' .. date .. '/index.json', function(body)
      if S.date ~= date or not body or body == cached then return end
      local t = decode(body)
      if t and t.sections then S.idx = t; swrite(f_idx(date), body); prefetch_pics(); refresh(true) end
    end, false)
    prefetch()                                          -- after the check, so new photos are known early
    return
  end
  S.status = 'Loading edition...'
  get(BASE .. 'editions/archive/' .. date .. '/index.json', function(body, err)
    if S.date ~= date then return end
    local t = body and decode(body) or nil
    if t and t.sections then
      S.idx = t
      swrite(f_idx(date), body)
      S.status = nil
      prefetch()
    else
      local old = sread(f_idx(date))
      local t2 = old and decode(old) or nil
      if t2 and t2.sections then S.idx = t2; S.status = 'Offline: showing the saved copy'
      else S.status = 'Could not load this edition (' .. tostring(err or 'bad data') .. '). Tap Refresh.' end
    end
  end, true)
end

local function fetch_archive(force)
  S.status = 'Checking for new editions...'
  get(BASE .. 'editions/archive.json', function(body, err)
    local t = body and decode(body) or nil
    if t and type(t.editions) == 'table' and #t.editions > 0 then
      S.archive = t
      swrite('archive.json', body)
      S.status = nil
      clean_cache()
      local latest = t.editions[1].date
      if S.screen == 'home' and (force or not S.date or not find_entry(S.date) or S.date ~= latest) then
        if not S.date or not find_entry(S.date) or force then open_edition(latest, force) end
      end
      if not S.date then open_edition(latest, false) end
    else
      if S.archive then S.status = 'Offline: showing saved editions'
      else S.status = 'Could not load editions (' .. tostring(err or 'bad data') .. '). Tap Refresh.' end
    end
  end, true)
end

local function do_refresh()
  S.failed, S.pic_bad = nil, {}
  fetch_archive(true)
  refresh()
end

------------------------------------------------------------------ navigation

local function go(screen, nofull)
  S.screen = screen
  S.lpage = 1
  refresh(not nofull)
end

-- defined as a local above
layout_article = function(a)
  local lines, source = {}, nil
  local parts = {}
  for _, p in ipairs(a.pages or {}) do
    local text = tostring(p)
    local keep = {}
    for ln in (text .. '\n'):gmatch('([^\n]*)\n') do
      if ln:match('^%s*Source:') then source = trim(ln) elseif trim(ln) ~= '' then keep[#keep + 1] = trim(ln) end
    end
    if #keep > 0 then parts[#parts + 1] = table.concat(keep, '\n') end
  end
  local body = table.concat(parts, ' ')
  lines = wrap(body, 'medium', W - 2 * MX)
  -- a boxed first letter two lines tall, when the story is long enough to flow around it
  local cap = body:match('^%u')
  if cap and #lines >= 4 and not body:find('\n') then
    local rest = body:sub(2)
    local side = wrap(rest, 'medium', W - 2 * MX - CAP_W)
    lines = { side[1], side[2] }
    for _, ln in ipairs(wrap(table.concat(side, ' ', 3), 'medium', W - 2 * MX)) do lines[#lines + 1] = ln end
  else
    cap = nil
  end
  local head = wrap(title_case(a.headline or ''), 'large', W - 2 * MX - 1, 4)
  local metatext = tostring(a.source or '') .. (a.published and (' - ' .. a.published) or '')
  local meta = wrap(metatext, 'small', W - 2 * MX, 2)
  local y0 = 64 + #head * LH.large + 8 + #meta * LH.small + 24
  local pic = pic_of(art_meta(S.sec, S.art))
  local pic_y = y0 - 6
  if pic then y0 = pic_y + pic.h + 4 + LH.small + 8 end
  local cap1 = fl((BODY_BOTTOM - y0) / BODY_STEP)
  local capn = fl((BODY_BOTTOM - 70) / BODY_STEP)
  local pages, i = {}, 1
  while i <= #lines do
    local cap = (#pages == 0) and cap1 or capn
    local take = math.min(cap, #lines - i + 1)
    pages[#pages + 1] = { from = i, to = i + take - 1 }
    i = i + take
  end
  if #pages == 0 then pages[1] = { from = 1, to = 0 } end
  while true do
    local last = pages[#pages]
    local limit = ((#pages == 1) and cap1 or capn) - EXTRA_LINES
    local count = last.to - last.from + 1
    if count <= limit then break end
    local keep_to = last.from + limit - 1
    pages[#pages + 1] = { from = keep_to + 1, to = last.to }
    last.to = keep_to
  end
  return { lines = lines, pages = pages, head = head, meta = meta, source = source, y0 = y0, cap = cap,
           pic = pic, pic_y = pic_y, pic_name = pic and pic_name(S.date, pic.file) or nil }
end

local function show_article(a)
  S.cur = a
  S.L = layout_article(a)
  S.failed = nil
  refresh(true)
end

local function load_article(si, ai)
  local meta = art_meta(si, ai)
  if not meta then return end
  S.sec, S.art, S.pg = si, ai, 1
  S.cur, S.L, S.failed = nil, nil, nil
  S.screen = 'read'
  local date = S.date
  local k = date .. ':' .. meta.id
  S.want = k
  local cached = sread(f_art(date, meta.id))
  local a = cached and decode(cached) or nil
  if a and a.pages then show_article(a); return end
  refresh(true)
  get(BASE .. 'editions/archive/' .. date .. '/a/' .. meta.id .. '.json', function(body, err)
    local t = body and decode(body) or nil
    if t and t.pages then
      swrite(f_art(date, meta.id), body)
      if S.want == k then show_article(t) end
    elseif S.want == k then
      S.failed = 'Could not load this story (' .. tostring(err or 'bad data') .. ').'
    end
  end, true)
end

local function turn(delta)
  if not S.L then return end
  local n = #S.L.pages
  local np = S.pg + delta
  if np < 1 or np > n then return end
  S.pg = np
  S.turns = S.turns + 1
  refresh(S.turns % FULL_EVERY == 0)
end

local function list_turn(delta, pages)
  local np = S.lpage + delta
  if np < 1 or np > pages then return end
  S.lpage = np
  refresh(true)
end

local function back()
  local sc = S.screen
  if sc == 'home' then return false end
  if sc == 'read' then S.want = nil; go('section')
  elseif sc == 'section' then go('home')
  elseif sc == 'qr' then go('read', true)
  elseif sc == 'editions' then go('home')
  elseif sc == 'summary' then go('editions')
  else go('home') end
  return true
end

------------------------------------------------------------------ drawing helpers

local function hit(x, y, w, h, fn) S.hits[#S.hits + 1] = { x = x, y = y + TOP, w = w, h = h, fn = fn } end
local function text(g, x, y, s, name) g:text(x, y, s, { font = font(name) }) end
local function rule(g, y, x1, x2, th)
  for i = 0, (th or 1) - 1 do g:line(x1 or MX, y + i, x2 or (W - MX), y + i) end
end
local function chevron_right(g, x, y) g:polyline({ x, y - 8, x + 8, y, x, y + 8 }) end
local function button(g, x, y, w, h, label, name, fn)
  g:rect(x, y, w, h, { line_width = 2 })
  local s = label
  while #s > 1 and tw(name, s) > w - 12 do s = s:sub(1, -2) end
  text(g, x + fl((w - tw(name, s)) / 2), y + fl((h - LH[name]) / 2), s, name)
  if fn then hit(x, y, w, h, fn) end
end

-- bold type: the host has one weight, so headings are struck twice, one pixel apart
local function bold(g, x, y, str, name) text(g, x, y, str, name); text(g, x + 1, y, str, name) end

local function topbar(g, label, right, fn)
  hit(0, 0, 240, 56, fn)
  g:polyline({ MX + 8, 18, MX, 28, MX + 8, 38 })
  text(g, MX + 22, 16, label, 'medium')
  if right then text(g, W - MX - tw('small', right), 18, right, 'small') end
  rule(g, 55, 0, W, 2)
end

-- pages of list items by cumulative height: items = { {h = n}, .. }
local function paginate(items, limit)
  local pages, from, used = {}, 1, 0
  for i, it in ipairs(items) do
    if used > 0 and used + it.h > limit then
      pages[#pages + 1] = { from = from, to = i - 1 }
      from, used = i, 0
    end
    used = used + it.h
  end
  if #items > 0 then pages[#pages + 1] = { from = from, to = #items } else pages[1] = { from = 1, to = 0 } end
  return pages
end

------------------------------------------------------------------ screens

local function draw_home(g)
  local idx = S.idx
  local mast = mast_image()
  local y
  if mast then
    local mh = tonumber(mast.height) or 89
    g:image(mast, fl((W - (tonumber(mast.width) or 432)) / 2), 8)
    y = 8 + mh + 4
  else
    local title = 'Godfrey Gazette'
    text(g, fl((W - tw('large', title)) / 2), 12, title, 'large')
    y = 52
  end
  do   -- tap the sun or moon to switch how photos are drawn
    local mark = mark_image()
    if mark then
      local mx, my = mast and fl(W / 2) - 14 or W - MX - 28, mast and 76 or 16
      g:image(mark, mx, my, { w = 28, h = 22 })
      hit(mx - 34, my - 18, 96, 44, function() set_dark(not S.dark) end)
    end
  end
  rule(g, y, MX, W - MX, 3); y = y + 3
  do  -- dateline row: the date on the left, the story count on the right
    local dl = idx and pretty_short(idx.date, idx.weekday) or (S.date and pretty_short(S.date) or 'Loading...')
    text(g, MX, y + 4, dl, 'small')
    if idx then
      local c = stories(story_count(idx))
      text(g, W - MX - tw('small', c), y + 4, c, 'small')
    end
    y = y + 28
  end
  rule(g, y, MX, W - MX, 1); y = y + 1
  local st = S.status
  if not st and S.pf and S.pf.total > 0 then st = 'Saving stories ' .. S.pf.done .. '/' .. S.pf.total end
  if st and idx then   -- a short status line under the dateline, only while there is one
    local l = wrap(st, 'small', W - 2 * MX, 1)[1] or ''
    text(g, fl((W - tw('small', l)) / 2), y + 2, l, 'small')
    y = y + LH.small + 4
  end
  y = y + 8

  if not idx then
    local msg = S.status or 'Loading the edition...'
    for _, ln in ipairs(wrap(msg, 'medium', W - 2 * MX, 6)) do text(g, MX, y, ln, 'medium'); y = y + 28 end
  else
    local secs = idx.sections or {}
    local s1 = secs[1]
    local a1 = s1 and s1.articles and s1.articles[1]
    local pic = pic_of(s1)                            -- the first section's banner is the lead story's photo
    local ih = pic and pic.h or 0
    local GRID_END = H - 74                           -- the grid may use space down to here
    local cells = {}
    for i = 1, #secs do cells[#cells + 1] = { sec = secs[i], i = i } end   -- every section, the first one included
    local rows = math.ceil(#cells / 2)
    local head_txt = a1 and title_case(a1.headline or '') or 'Today in brief'
    local deck_txt = a1 and trim(a1.summary or '') or first_sentences(idx.briefing or '', 3)

    -- pick the richest lead that still leaves the grid rows tall enough (plan = headline lines, deck lines, photo shown)
    local nh = #wrap(head_txt, 'large', W - 2 * MX, 3)          -- headline lines it really needs (at most 3)
    local plans = { { nh, 2, true }, { nh, 1, true }, { nh, 0, true }, { math.min(nh, 2), 0, false } }
    local hl, deck, show_img, lead_h, rh
    for _, p in ipairs(plans) do
      hl = wrap(head_txt, 'large', W - 2 * MX, p[1])
      deck = (p[2] > 0 and deck_txt ~= '') and wrap(deck_txt, 'small', W - 2 * MX, p[2]) or {}
      show_img = p[3] and pic ~= nil
      lead_h = 22 + #hl * LH.large + 4 + (#deck > 0 and (#deck * LH.small + 6) or 0)
        + (show_img and (ih + 6) or 0) + 26
      rh = fl((GRID_END - y - lead_h) / rows)
      if rh >= 96 then break end
    end
    rh = math.max(60, rh)

    -- kicker: the section on the left, the source on the right
    if s1 then
      bold(g, MX, y, string.upper(s1.name or ''), 'small')
      local src = a1 and tostring(a1.source or '') or ''
      while #src > 1 and tw('small', src) > 200 do src = src:sub(1, -2) end
      if src ~= '' then text(g, W - MX - tw('small', src), y, src, 'small') end
    end
    local top_lead = y
    y = y + 22
    for _, ln in ipairs(hl) do
      bold(g, fl((W - tw('large', ln)) / 2), y, ln, 'large'); y = y + LH.large
    end
    y = y + 4
    for _, ln in ipairs(deck) do
      text(g, fl((W - tw('small', ln)) / 2), y, ln, 'small'); y = y + LH.small
    end
    if #deck > 0 then y = y + 6 end
    if show_img then
      draw_pic(g, pic, y)
      y = y + ih + 6
    end
    if a1 then hit(0, top_lead, W, y - top_lead, function() load_article(1, 1) end) end
    -- credit on the left, a link to the whole section on the right
    local credit = show_img and tostring(pic.credit or '') or ''
    local more = s1 and ('More in ' .. (s1.name or '') .. ' >') or ''
    if tw('small', credit) + tw('small', more) + 16 > W - 2 * MX then more = 'More >' end
    if credit ~= '' then text(g, MX, y, credit, 'small') end
    if more ~= '' then
      text(g, W - MX - tw('small', more), y, more, 'small')
      hit(W - MX - tw('small', more) - 12, y - 6, tw('small', more) + 24, 32, function() S.sec = 1; go('section') end)
    end
    y = y + 26

    -- every section as a cell in a two column grid
    local colw = fl((W - 2 * MX) / 2)
    local maxl = math.max(1, fl((rh - 6 - 22 - 4) / LH.small))
    for r = 1, rows do
      local top = y + (r - 1) * rh
      rule(g, top, MX, W - MX, 1)
      for c = 1, 2 do
        local cell = cells[(r - 1) * 2 + c]
        if cell then
          local x = MX + (c - 1) * colw
          local tx = x + (c == 2 and 12 or 0)
          local cwid = colw - 12
          if c == 2 then g:line(x, top + 1, x, top + rh - 1) end
          do
            local sec = cell.sec
            local lbl = string.upper(sec.name or '')
            while #lbl > 1 and tw('small', lbl) + 1 > cwid do lbl = lbl:sub(1, -2) end
            bold(g, tx, top + 6, lbl, 'small')
            local ly = top + 6 + 22
            local left = maxl
            -- headlines, as many as fit; the lead story already has the front page, so section 1 starts at story 2
            for ai = (cell.i == 1 and 2 or 1), #(sec.articles or {}) do
              if left < 1 then break end
              local hl = wrap(sec.articles[ai].headline or '', 'small', cwid, math.min(3, left))
              if #hl == 0 then break end
              if ai > (cell.i == 1 and 2 or 1) then ly = ly + 4 end
              for _, ln in ipairs(hl) do text(g, tx, ly, ln, 'small'); ly = ly + LH.small end
              left = left - #hl
            end
            if ly == top + 6 + 22 then   -- no stories listed: show the short brief instead
              for _, ln in ipairs(wrap(sec.brief or '', 'small', cwid, maxl)) do text(g, tx, ly, ln, 'small'); ly = ly + LH.small end
            end
            local si = cell.i
            hit(x, top, colw, rh, function() S.sec = si; go('section') end)
          end
        end
      end
    end
  end
  -- the build number, bottom right, so a photo of the screen shows which version is installed
  do
    local v = 'v' .. VERSION
    text(g, W - MX - tw('small', v), H - 74 + 2, v, 'small')
  end
  -- footer: the edition (tap to change it) on the left, Refresh on the right
  rule(g, H - 52, MX, W - MX, 1)
  local label = 'Past editions'
  local bw = W - 2 * MX - 122
  while tw('small', label) > bw - 52 and #label > 12 do label = label:sub(1, -2) end
  button(g, MX, H - 46, bw, 38, label, 'small', function()
    if S.archive then S.sel = nil; go('editions') else do_refresh() end
  end)
  g:polyline({ MX + bw - 28, H - 32, MX + bw - 20, H - 24, MX + bw - 12, H - 32 })   -- down chevron
  button(g, W - MX - 110, H - 46, 110, 38, 'Refresh', 'small', do_refresh)
end

local function draw_section(g)
  local idx = S.idx
  local sec = idx and idx.sections and idx.sections[S.sec]
  if not sec then go('home'); return end
  local nsec = #idx.sections
  topbar(g, 'Front page', 'Section ' .. S.sec .. ' of ' .. nsec, function() go('home') end)
  bold(g, MX, 62, sec.name, 'large')
  local cnt = stories(#sec.articles)
  text(g, W - MX - tw('small', cnt), 70, cnt, 'small')
  rule(g, 100, MX, W - MX, 2); rule(g, 105, MX, W - MX, 1)
  local LIST_TOP, LIST_BOTTOM = 116, H - 40
  local pic = pic_of(sec)
  if pic then
    draw_pic(g, pic, LIST_TOP)
    text(g, MX, LIST_TOP + pic.h + 3, tostring(pic.credit or ''), 'small')
    LIST_TOP = LIST_TOP + pic.h + 3 + LH.small + 5
    rule(g, LIST_TOP, MX, W - MX, 1)
    LIST_TOP = LIST_TOP + 8
  end
  local items = {}
  for i, a in ipairs(sec.articles) do
    local hl = wrap(a.headline or '', 'medium', W - 2 * MX, 3)
    items[i] = { hl = hl, h = #hl * LH.medium + 6 + LH.small + 20 }
  end
  -- a little tight for one screen: take up to 8 px out of each story's spacing
  local pad = 20
  do
    local used = 0
    for _, it in ipairs(items) do used = used + it.h end
    local over = used - (LIST_BOTTOM - LIST_TOP)
    if #items > 0 and over > 0 and over <= 8 * #items then
      local cut = math.ceil(over / #items)
      pad = pad - cut
      for _, it in ipairs(items) do it.h = it.h - cut end
    end
  end
  local pages = paginate(items, LIST_BOTTOM - LIST_TOP)
  if S.lpage > #pages then S.lpage = #pages end
  local pg = pages[S.lpage]
  -- when the whole list fits, share the spare height between the stories
  local extra = 0
  if #pages == 1 and #items > 0 then
    local used = 0
    for _, it in ipairs(items) do used = used + it.h end
    extra = math.min(16, math.max(0, fl((LIST_BOTTOM - LIST_TOP - used) / #items)))
  end
  local y = LIST_TOP
  for i = pg.from, pg.to do
    local it, a = items[i], sec.articles[i]
    local top = y
    for _, ln in ipairs(it.hl) do text(g, MX, y, ln, 'medium'); y = y + LH.medium end
    y = y + 6
    local src = tostring(a.source or '')
    while #src > 1 and tw('small', src) > W - 2 * MX do src = src:sub(1, -2) end
    text(g, MX, y, src, 'small')
    y = y + LH.small + fl(pad / 2) + fl(extra / 2)
    rule(g, y, MX, W - MX, 1)
    y = y + (pad - fl(pad / 2)) + fl((extra + 1) / 2)
    hit(0, top, W, y - top, function() load_article(S.sec, i) end)
  end
  local nxt = idx.sections[S.sec + 1]
  local hint = nxt and ('Swipe left: ' .. nxt.name) or ''
  text(g, MX, H - 34, wrap(hint, 'small', 300, 1)[1] or '', 'small')
  if #pages > 1 then
    local pt = 'List ' .. S.lpage .. '/' .. #pages
    text(g, W - MX - tw('small', pt), H - 34, pt, 'small')
  end
  S.list_pages = #pages
end

local function draw_read(g)
  local idx = S.idx
  local sec = idx and idx.sections and idx.sections[S.sec]
  local meta = art_meta(S.sec, S.art)
  if not sec or not meta then go('home'); return end
  local L = S.L
  local right = L and ('Page ' .. S.pg .. ' of ' .. #L.pages) or nil
  topbar(g, sec.name, right, function() S.want = nil; go('section') end)
  if not L then
    local y = 80
    text(g, MX, y, meta.headline or '', 'large'); y = y + 40
    local msg = S.failed or 'Loading the story...'
    for _, ln in ipairs(wrap(msg, 'medium', W - 2 * MX, 4)) do text(g, MX, y, ln, 'medium'); y = y + 28 end
    if S.failed then button(g, MX, y + 10, 160, 52, 'Try again', 'medium', function() load_article(S.sec, S.art) end) end
    return
  end
  local P = L.pages[S.pg]
  local y
  if S.pg == 1 then
    y = 64
    for _, ln in ipairs(L.head) do bold(g, MX, y, ln, 'large'); y = y + LH.large end
    y = y + 8
    for _, ln in ipairs(L.meta) do text(g, MX, y, ln, 'small'); y = y + LH.small end
    y = y + 6
    rule(g, y, MX, W - MX, 2)
    if L.pic then
      draw_pic(g, L.pic, L.pic_y)
      text(g, MX, L.pic_y + L.pic.h + 4, tostring(L.pic.credit or ''), 'small')
    end
    y = L.y0
    if L.cap then
      g:rect(MX, y + 2, 48, 48, { line_width = 2 })
      bold(g, MX + fl((48 - tw('large', L.cap)) / 2), y + 2 + 9, L.cap, 'large')
    end
  else
    y = 70
  end
  for i = P.from, P.to do text(g, MX + ((L.cap and i <= 2) and CAP_W or 0), y, L.lines[i], 'medium'); y = y + BODY_STEP end
  local n = #L.pages
  if S.pg == n then
    if L.source then text(g, MX, y + 4, wrap(L.source, 'small', W - 2 * MX, 2)[1], 'small') end
    local nxt = sec.articles[S.art + 1]
    local verified = S.cur and S.cur.url_verified == true and type(S.cur.url) == 'string'
    local btns = {}
    if verified then btns[#btns + 1] = { 'QR code', function() S.qr = nil; go('qr') end } end
    if nxt then btns[#btns + 1] = { 'Next story', function() load_article(S.sec, S.art + 1) end } end
    btns[#btns + 1] = { 'Section', function() S.want = nil; go('section') end }
    local gap = 8
    local bw = fl((W - 2 * MX - gap * (#btns - 1)) / #btns)
    for i, b in ipairs(btns) do button(g, MX + (i - 1) * (bw + gap), H - 62, bw, 50, b[1], 'small', b[2]) end
  else
    -- progress bar and hints
    g:rect(MX, H - 54, W - 2 * MX, 8, { line_width = 1 })
    g:rect(MX, H - 54, math.max(4, fl((W - 2 * MX) * S.pg / n)), 8, { fill = true })
    text(g, MX, H - 36, S.pg > 1 and 'Tap left: back' or 'Tap right: next page', 'small')
    if S.pg > 1 and S.pg < n then
      local t = 'Tap right: next page'
      text(g, W - MX - tw('small', t), H - 36, t, 'small')
    end
  end
end

local function draw_qr(g)
  local a, meta = S.cur, art_meta(S.sec, S.art)
  if not (a and meta and a.url) then go('read', true); return end
  topbar(g, 'Back to story', 'Scan to read more', function() go('read', true) end)
  local y = 70
  for _, ln in ipairs(wrap(meta.headline or '', 'medium', W - 2 * MX, 3)) do text(g, MX, y, ln, 'medium'); y = y + LH.medium end
  text(g, MX, y + 2, tostring(meta.source or ''):sub(1, 50), 'small')
  if not S.qr or S.qr.url ~= a.url then
    if S.qr and S.qr.img then pcall(function() S.qr.img:release() end) end
    local ok, img = pcall(function() return ctx.qr:encode(a.url) end)
    S.qr = { url = a.url, img = (ok and img) or nil }
  end
  local qy = 200
  if S.qr.img then
    local w = tonumber(S.qr.img.width) or 0
    local size = w > 0 and w * math.max(1, fl(330 / w)) or 330
    -- in dark mode the code and a margin around it are drawn as a negative, so cameras see black on white
    if S.dark then g:rect(fl((W - size) / 2) - 16, qy - 16, size + 32, size + 32, { fill = true }) end
    pcall(function() g:image(S.qr.img, fl((W - size) / 2), qy, { w = size, h = size, invert = S.dark or nil }) end)
    qy = qy + size + 22
  else
    text(g, MX, qy, 'Could not make a QR code here.', 'medium'); qy = qy + 40
  end
  text(g, MX, qy, 'Point your phone camera at the code.', 'small'); qy = qy + 28
  local shown = tostring(a.url):gsub('^https?://', ''):gsub('^www%.', '')
  for _, ln in ipairs(wrap(shown, 'small', W - 2 * MX, 3)) do text(g, MX, qy, ln, 'small'); qy = qy + LH.small end
  button(g, MX, H - 76, W - 2 * MX, 56, 'Done', 'medium', function() go('read', true) end)
end

local function draw_editions(g)
  local eds = (S.archive and S.archive.editions) or {}
  topbar(g, 'Front page', 'Last 7 days', function() go('home') end)
  text(g, MX, 64, 'Choose edition', 'large')
  button(g, W - MX - 176, 64, 176, 48, S.dark and 'Photos: dark' or 'Photos: light', 'small', function() set_dark(not S.dark) end)
  text(g, MX, 98, #eds == 1 and '1 edition available' or (#eds .. ' editions available'), 'small')
  rule(g, 124, MX, W - MX, 2); rule(g, 129, MX, W - MX, 1)
  local items = {}
  for i, e in ipairs(eds) do
    local pv = wrap(first_sentences(e.briefing or '', 2), 'small', W - 2 * MX, 3)
    items[i] = { pv = pv, h = LH.medium + 6 + #pv * LH.small + 6 + LH.small + 18 }
  end
  local pages = paginate(items, (H - 56) - 140)
  if S.lpage > #pages then S.lpage = #pages end
  local pg = pages[S.lpage]
  local y = 140
  for i = pg.from, pg.to do
    local e, it = eds[i], items[i]
    local top = y
    local tagtxt = (i == 1) and ((S.date == e.date) and 'Latest, open' or 'Latest') or ((S.date == e.date) and 'Open' or nil)
    local room = W - 2 * MX - (tagtxt and (tw('small', tagtxt) + 32) or 0)
    local dtxt = pretty(e.date, e.weekday)
    if tw('medium', dtxt) > room then dtxt = pretty_short(e.date, e.weekday) end
    while #dtxt > 1 and tw('medium', dtxt) > room do dtxt = dtxt:sub(1, -2) end
    text(g, MX, y, dtxt, 'medium')
    if i == 1 then
      local tag = (S.date == e.date) and 'Latest, open' or 'Latest'
      local tgw = tw('small', tag) + 16
      g:rect(W - MX - tgw, y, tgw, 26, { line_width = 2 })
      text(g, W - MX - tgw + 8, y + 3, tag, 'small')
    elseif S.date == e.date then
      local tag = 'Open'
      local tgw = tw('small', tag) + 16
      g:rect(W - MX - tgw, y, tgw, 26, { line_width = 2 })
      text(g, W - MX - tgw + 8, y + 3, tag, 'small')
    end
    y = y + LH.medium + 6
    for _, ln in ipairs(it.pv) do text(g, MX, y, ln, 'small'); y = y + LH.small end
    y = y + 6
    text(g, MX, y, stories(tonumber(e.stories) or 0) .. ' - tap to read the summary', 'small')
    y = y + LH.small + 8
    rule(g, y, MX, W - MX, 1)
    y = y + 10
    hit(0, top, W, y - top, function() S.sel = e.date; go('summary') end)
  end
  if #pages > 1 then
    local pt = 'List ' .. S.lpage .. '/' .. #pages .. ' - swipe up'
    text(g, W - MX - tw('small', pt), H - 34, pt, 'small')
  else
    text(g, MX, H - 34, 'Older days appear as published', 'small')
  end
  S.list_pages = #pages
end

local function draw_summary(g)
  local e = S.sel and find_entry(S.sel)
  if not e then go('editions'); return end
  topbar(g, 'Editions', 'Edition summary', function() go('editions') end)
  local y = 70
  for _, ln in ipairs(wrap(pretty(e.date, e.weekday), 'large', W - 2 * MX, 2)) do text(g, MX, y, ln, 'large'); y = y + LH.large end
  text(g, MX, y + 4, 'The Godfrey Gazette - ' .. stories(tonumber(e.stories) or 0), 'small')
  y = y + 34
  rule(g, y, MX, W - MX, 2); rule(g, y + 5, MX, W - MX, 1)
  y = y + 18
  text(g, MX, y, 'THIS EDITION IN BRIEF', 'small'); y = y + 28
  for _, ln in ipairs(wrap(e.briefing or 'No summary for this edition.', 'medium', W - 2 * MX, 13)) do
    text(g, MX, y, ln, 'medium'); y = y + LH.medium + 2
  end
  y = y + 6
  text(g, MX, y, 'Summary written by Claude from this edition', 'small'); y = y + 30
  local cached = sread(f_idx(e.date))
  local idx = cached and decode(cached) or nil
  if idx and idx.sections and y < H - 240 then
    for _, sec in ipairs(idx.sections) do
      if y > H - 150 then break end
      rule(g, y, MX, W - MX, 1)
      text(g, MX, y + 5, sec.name, 'small')
      local c = tostring(#(sec.articles or {}))
      text(g, W - MX - tw('small', c), y + 5, c, 'small')
      y = y + 30
    end
    rule(g, y, MX, W - MX, 1)
  end
  local bw = fl((W - 2 * MX - 12) / 2)
  button(g, MX, H - 76, bw, 56, 'Open edition', 'small', function()
    local d = e.date
    S.screen = 'home'
    if S.date == d and S.idx then refresh(true) else open_edition(d, false) end
    refresh(true)
  end)
  button(g, MX + bw + 12, H - 76, bw, 56, 'Cancel', 'small', function() go('editions') end)
end

------------------------------------------------------------------ host callbacks

-- draws everything TOP pixels lower, so no screen has to know about the blank strip
local function shifted(g)
  local p = {}
  function p.text(_, x, y, str, o) return g:text(x, y + TOP, str, o) end
  function p.line(_, x1, y1, x2, y2, o) return g:line(x1, y1 + TOP, x2, y2 + TOP, o) end
  function p.rect(_, x, y, w, h, o) return g:rect(x, y + TOP, w, h, o) end
  function p.polyline(_, pts, o)
    local q = {}
    for i, v in ipairs(pts) do q[i] = (i % 2 == 0) and (v + TOP) or v end
    return g:polyline(q, o)
  end
  function p.image(_, img, x, y, ...) return g:image(img, x, y + TOP, ...) end
  return setmetatable(p, { __index = function(_, k) return function(_, ...) return g[k](g, ...) end end })
end

function on_draw(_, g)
  S.hits = {}
  S.frame, S.pic_shown, S.pic_box = S.frame + 1, nil, nil
  g:clear(0)                                          -- own the whole frame, white
  g = shifted(g)
  local sc = S.screen
  if sc == 'home' then draw_home(g)
  elseif sc == 'section' then draw_section(g)
  elseif sc == 'read' then draw_read(g)
  elseif sc == 'qr' then draw_qr(g)
  elseif sc == 'editions' then draw_editions(g)
  elseif sc == 'summary' then draw_summary(g)
  else draw_home(g) end
  sweep_pics(false)
end

-- API 2.x sends pointer events (down / move / hold / up, the gesture on up); older hosts sent one
-- touch event per gesture. Both become one touch-like event; nil for a phase to skip.
local function as_touch(ev)
  if ev.type ~= 'pointer' then return ev end
  if ev.phase ~= 'up' then return nil end
  local gs = ev.gesture
  if gs == 'double_tap' then gs = 'tap' end
  return { type = 'touch', gesture = gs, x = ev.x, y = ev.y }
end

local last_key, last_key_ms = nil, nil
local function key_accepted(ev)
  local ph = ev.phase or ev.action or ev.state
  if ph == 'up' or ph == 'release' or ph == 'released' or ev.pressed == false or ev.down == false then return false end
  local t = tonumber(ev.time_ms) or now_ms()
  if last_key == ev.key and last_key_ms and t - last_key_ms >= 0 and t - last_key_ms < 250 then return false end
  last_key, last_key_ms = ev.key, t
  return true
end

local function tap(x, y)
  for _, h in ipairs(S.hits) do
    if x >= h.x and x < h.x + h.w and y >= h.y and y < h.y + h.h then h.fn(); return true end
  end
  if S.screen == 'read' and S.L then
    if x < fl(W / 3) then turn(-1) else turn(1) end
    return true
  end
  return false
end

local function swipe(gs)
  local sc = S.screen
  if sc == 'read' then
    if gs == 'swipe_left' then turn(1) elseif gs == 'swipe_right' then turn(-1) end
  elseif sc == 'section' then
    local n = S.idx and #S.idx.sections or 0
    if gs == 'swipe_left' and S.sec < n then S.sec = S.sec + 1; S.lpage = 1; refresh(true)
    elseif gs == 'swipe_right' and S.sec > 1 then S.sec = S.sec - 1; S.lpage = 1; refresh(true)
    elseif gs == 'swipe_up' then list_turn(1, S.list_pages or 1)
    elseif gs == 'swipe_down' then list_turn(-1, S.list_pages or 1) end
  elseif sc == 'editions' then
    if gs == 'swipe_up' then list_turn(1, S.list_pages or 1) elseif gs == 'swipe_down' then list_turn(-1, S.list_pages or 1) end
  elseif sc == 'home' then
    if gs == 'long' then do_refresh() end
  end
end

function on_input(_, ev)
  if type(ev) ~= 'table' then return false end
  ev = as_touch(ev)
  if not ev then return true end
  if ev.type == 'key' and ev.key == 'back' then
    local st = ev.phase or ev.state
    if st ~= nil and st ~= 'up' then return true end      -- Back acts on its release
    return back()
  end
  if ev.type == 'key' then
    if not key_accepted(ev) then return true end
    local k = ev.key
    if S.screen == 'read' then
      if k == 'down' or k == 'right' then turn(1) elseif k == 'up' or k == 'left' then turn(-1) end
    elseif S.screen == 'section' then   -- side buttons move between sections (swipe up and down still page the list)
      local n = S.idx and #S.idx.sections or 0
      if k == 'down' and S.sec < n then S.sec = S.sec + 1; S.lpage = 1; refresh(true)
      elseif k == 'up' and S.sec > 1 then S.sec = S.sec - 1; S.lpage = 1; refresh(true) end
    elseif S.screen == 'editions' then
      if k == 'down' then list_turn(1, S.list_pages or 1) elseif k == 'up' then list_turn(-1, S.list_pages or 1) end
    end
    return true
  end
  if ev.type == 'touch' then
    local gs = ev.gesture
    if gs ~= 'tap' and (ev.x or 0) == 0 and (ev.y or 0) == 0 and gs ~= 'long' then return true end
    local b, x, y = S.pic_box, ev.x or 0, ev.y or 0
    if gs == 'long' and b and x >= b.x and x < b.x + b.w and y >= b.y and y < b.y + b.h then
      set_dark(not S.dark)                              -- holding a photo switches it between light and dark mode
      return true
    end
    if gs == 'tap' then tap(ev.x or 0, ev.y or 0) else swipe(gs) end
    return true
  end
  return false
end

function on_load(c)
  c = c or ctx
  S.dark = sread('photo_mode.txt') == 'dark'
  local cached = sread('archive.json')
  local t = cached and decode(cached) or nil
  if t and type(t.editions) == 'table' and #t.editions > 0 then
    S.archive = t
    open_edition(t.editions[1].date, false)            -- shows the saved copy at once, offline too
  end
  fetch_archive(false)
  fetch_mast()
  refresh(true)
end

function on_leave()
  if S.mast then pcall(function() S.mast:release() end); S.mast = nil; S.mast_tried = false end
  sweep_pics(true)
  pcall(function() ctx.net:keep_wifi(1) end)
end

-- Test hook (a Lua run on the PC): never set on the device.
if rawget(_G, '__TEST') then
  __TEST.api = { S = S, json_decode = json_decode, wrap = wrap, layout_article = layout_article,
                 paginate = paginate, first_sentences = first_sentences, pretty = pretty }
end

local L = require('layer')
function on_draw(c, gg)
  gg:clear(0)
  L.begin()
  L.text(20, 20, 'Marginalia test: Paladin. Guard. 58/80', 20)
  L.text(20, 50, 'Sir Escargot', 32, { bold = true })
  L.sprite('hand_gilt_1', 20, 100)
  L.text(28, 128, 'Paladin', 18, { align = 'center', w = 106 })
  L.hatch(200, 120, 84, 14, 4)
  L.sprite('foe_pipe_monkey', 300, 100)
  L.flush(gg)
end
function on_input() return true end
function on_load() end
if rawget(_G, '__TEST') then __TEST.api = { L = L } end

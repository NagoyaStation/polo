local Config = require("src.config")
local Characters = require("src.characters")
local Resources = require("src.resources")
local Entities = require("src.entities")

local Game = {
  characters = {}, projectiles = {}, selectedIndex = 1, scroll = 0, team = 1, mode = "faction",
}

local function setColor(color)
  love.graphics.setColor(color[1], color[2], color[3], color[4] or 1)
end

local function arena()
  local w, h = love.graphics.getWidth(), love.graphics.getHeight()
  return { left = Config.sidebarWidth, top = 0, right = w, bottom = h }
end

local function selectedRole()
  return Characters[Game.selectedIndex] or Characters[1]
end

local function cleanup()
  local alive = {}
  for _, c in ipairs(Game.characters) do if c.alive then table.insert(alive, c) end end
  Game.characters = alive
  local shots = {}
  for _, p in ipairs(Game.projectiles) do if p.alive then table.insert(shots, p) end end
  Game.projectiles = shots
end

function Game.load()
  love.graphics.setBackgroundColor(0.08, 0.09, 0.11, 1)
  Resources.load(Characters)
  Game.reset()
end

function Game.reset()
  Game.characters = {}
  Game.projectiles = {}
  local a = arena()
  for i = 1, 6 do
    local leftRole = Characters[((i - 1) % #Characters) + 1]
    local rightRole = Characters[((i + 11) % #Characters) + 1]
    table.insert(Game.characters, Entities.newCharacter(leftRole, a.left + 120, 80 + i * 82, 1))
    table.insert(Game.characters, Entities.newCharacter(rightRole, a.right - 120, 80 + i * 82, 2))
  end
end

function Game.update(dt)
  local a = arena()
  for _, c in ipairs(Game.characters) do Entities.updateCharacter(c, Game.characters, Game.projectiles, a, dt) end
  for _, p in ipairs(Game.projectiles) do Entities.updateProjectile(p, Game.characters, a, dt) end
  cleanup()
end

local function drawSidebar()
  love.graphics.setColor(0.12, 0.13, 0.16, 1)
  love.graphics.rectangle("fill", 0, 0, Config.sidebarWidth, love.graphics.getHeight())
  love.graphics.setFont(Resources.fonts.large)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.print("Polo 小球 Lua", 18, 16)
  love.graphics.setFont(Resources.fonts.small)
  love.graphics.setColor(0.75, 0.78, 0.85, 1)
  love.graphics.print("点击左侧选角色，点击战场放置。Tab切换阵营，R重开。", 18, 54)

  local y = 90 + Game.scroll
  for i, role in ipairs(Characters) do
    local rowH = 54
    if y + rowH > 80 and y < love.graphics.getHeight() then
      local active = i == Game.selectedIndex
      if active then love.graphics.setColor(0.23, 0.38, 0.62, 1) else love.graphics.setColor(0.17, 0.18, 0.22, 1) end
      love.graphics.rectangle("fill", 12, y, Config.sidebarWidth - 24, rowH - 6, 6, 6)
      setColor(role.color)
      love.graphics.circle("fill", 34, y + 22, 12)
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.setFont(Resources.fonts.normal)
      love.graphics.print(role.name, 54, y + 8)
      love.graphics.setFont(Resources.fonts.small)
      love.graphics.setColor(0.7, 0.74, 0.8, 1)
      love.graphics.print(role.typeName .. "  HP " .. role.hp .. "  ATK " .. role.atk, 54, y + 30)
    end
    y = y + rowH
  end
end

local function drawArena()
  local a = arena()
  love.graphics.setColor(0.16, 0.2, 0.24, 1)
  love.graphics.rectangle("fill", a.left, a.top, a.right - a.left, a.bottom - a.top)
  love.graphics.setColor(0.2, 0.25, 0.3, 1)
  for x = a.left, a.right, 64 do love.graphics.line(x, a.top, x, a.bottom) end
  for y = a.top, a.bottom, 64 do love.graphics.line(a.left, y, a.right, y) end

  for _, p in ipairs(Game.projectiles) do Entities.drawProjectile(p) end
  for _, c in ipairs(Game.characters) do Entities.drawCharacter(c, Resources) end

  love.graphics.setFont(Resources.fonts.medium)
  love.graphics.setColor(1, 1, 1, 0.88)
  local role = selectedRole()
  local teamName = Game.team == 1 and "蓝队" or "红队"
  love.graphics.print("当前: " .. role.name .. " / " .. teamName, a.left + 20, 18)
  love.graphics.setFont(Resources.fonts.small)
  love.graphics.setColor(0.78, 0.82, 0.9, 1)
  love.graphics.print(role.desc or "", a.left + 20, 48)
end

function Game.draw()
  drawArena()
  drawSidebar()
end

function Game.mousepressed(x, y, button)
  if button ~= 1 then return end
  if x < Config.sidebarWidth then
    local idx = math.floor((y - 90 - Game.scroll) / 54) + 1
    if idx >= 1 and idx <= #Characters then Game.selectedIndex = idx end
    return
  end
  if #Game.characters < Config.maxCharacters then
    table.insert(Game.characters, Entities.newCharacter(selectedRole(), x, y, Game.team))
  end
end

function Game.wheelmoved(_, y)
  Game.scroll = math.min(0, Game.scroll + y * 34)
end

function Game.keypressed(key)
  if key == "r" then Game.reset() end
  if key == "tab" then Game.team = Game.team == 1 and 2 or 1 end
  if key == "space" then
    local a = arena()
    local role = Characters[love.math.random(#Characters)]
    local team = love.math.random(2)
    local x = team == 1 and a.left + 90 or a.right - 90
    local y = love.math.random(a.top + 60, a.bottom - 60)
    table.insert(Game.characters, Entities.newCharacter(role, x, y, team))
  end
end

return Game

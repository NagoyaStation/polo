local Config = require("src.config")

local Entities = {}

local function setColor(color)
  love.graphics.setColor(color[1], color[2], color[3], color[4] or 1)
end

local function dist(a, b)
  local dx, dy = a.x - b.x, a.y - b.y
  return math.sqrt(dx * dx + dy * dy), dx, dy
end

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

function Entities.newCharacter(role, x, y, team)
  return {
    role = role, x = x, y = y, team = team or 1,
    hp = role.hp, maxHp = role.hp, atk = role.atk, range = role.range,
    speed = (role.speed or 2) * 45, cooldown = role.cooldown or 1,
    attackTimer = love.math.random() * 0.5, radius = Config.characterRadius,
    alive = true, target = nil, flash = 0, facing = 1,
  }
end

function Entities.newProjectile(owner, target)
  local d, dx, dy = dist(target, owner)
  if d < 0.001 then d = 1 end
  return {
    x = owner.x, y = owner.y, team = owner.team, owner = owner,
    vx = -dx / d * Config.projectileSpeed, vy = -dy / d * Config.projectileSpeed,
    damage = owner.atk, radius = Config.projectileRadius, life = 2.2, alive = true,
    color = owner.role.color,
  }
end

function Entities.findTarget(actor, characters)
  local best, bestD = nil, math.huge
  for _, other in ipairs(characters) do
    if other ~= actor and other.alive and other.team ~= actor.team then
      local d = dist(actor, other)
      if d < bestD then best, bestD = other, d end
    end
  end
  return best, bestD
end

function Entities.damage(target, amount)
  target.hp = target.hp - amount
  target.flash = 0.12
  if target.hp <= 0 then
    target.hp = 0
    target.alive = false
  end
end

function Entities.updateCharacter(actor, characters, projectiles, bounds, dt)
  if not actor.alive then return end
  actor.flash = math.max(0, actor.flash - dt)
  actor.attackTimer = math.max(0, actor.attackTimer - dt)
  local target, d = Entities.findTarget(actor, characters)
  actor.target = target
  if not target then return end

  local dx, dy = target.x - actor.x, target.y - actor.y
  if d > 0.001 then
    local desired = actor.role.isRanged and actor.range * 0.72 or actor.radius + target.radius + 4
    local dir = d > desired and 1 or -0.45
    if not actor.role.isRanged and d < desired then dir = 0 end
    actor.x = actor.x + dx / d * actor.speed * dir * dt
    actor.y = actor.y + dy / d * actor.speed * dir * dt
    actor.facing = dx >= 0 and 1 or -1
  end

  actor.x = clamp(actor.x, bounds.left + actor.radius, bounds.right - actor.radius)
  actor.y = clamp(actor.y, bounds.top + actor.radius, bounds.bottom - actor.radius)

  if d <= actor.range and actor.attackTimer <= 0 then
    actor.attackTimer = actor.cooldown
    if actor.role.isRanged then
      table.insert(projectiles, Entities.newProjectile(actor, target))
    else
      Entities.damage(target, actor.atk)
    end
  end
end

function Entities.updateProjectile(p, characters, bounds, dt)
  if not p.alive then return end
  p.life = p.life - dt
  p.x = p.x + p.vx * dt
  p.y = p.y + p.vy * dt
  if p.life <= 0 or p.x < bounds.left or p.x > bounds.right or p.y < bounds.top or p.y > bounds.bottom then
    p.alive = false
    return
  end
  for _, c in ipairs(characters) do
    if c.alive and c.team ~= p.team then
      local d = dist(p, c)
      if d <= c.radius + p.radius then
        Entities.damage(c, p.damage)
        p.alive = false
        return
      end
    end
  end
end

function Entities.drawCharacter(c, resources)
  if not c.alive then return end
  local img = resources.get(c.role.idleImage)
  love.graphics.setColor(1, 1, 1, 1)
  if img then
    local w, h = img:getWidth(), img:getHeight()
    local scale = math.min(64 / w, 64 / h)
    love.graphics.draw(img, c.x, c.y, 0, scale * c.facing, scale, w / 2, h / 2)
  else
    setColor(c.role.color)
    love.graphics.circle("fill", c.x, c.y, c.radius)
  end

  if c.flash > 0 then
    love.graphics.setColor(1, 1, 1, 0.65)
    love.graphics.circle("fill", c.x, c.y, c.radius + 4)
  end

  if c.team == 1 then
    love.graphics.setColor(0.25, 0.55, 1, 1)
  else
    love.graphics.setColor(1, 0.25, 0.25, 1)
  end
  love.graphics.circle("line", c.x, c.y, c.radius + 3)

  local bw, bh = 54, 6
  local hpRate = c.maxHp > 0 and c.hp / c.maxHp or 0
  love.graphics.setColor(0, 0, 0, 0.45)
  love.graphics.rectangle("fill", c.x - bw / 2, c.y - 46, bw, bh, 2, 2)
  love.graphics.setColor(0.2, 0.9, 0.35, 1)
  love.graphics.rectangle("fill", c.x - bw / 2, c.y - 46, bw * hpRate, bh, 2, 2)
end

function Entities.drawProjectile(p)
  if not p.alive then return end
  setColor(p.color or {1, 1, 1, 1})
  love.graphics.circle("fill", p.x, p.y, p.radius)
end

return Entities

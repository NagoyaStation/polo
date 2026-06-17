local Resources = { images = {}, fonts = {} }

local function exists(path)
  return path and love.filesystem.getInfo(path) ~= nil
end

function Resources.load(characters)
  Resources.fonts.small = love.graphics.newFont(13)
  Resources.fonts.normal = love.graphics.newFont(16)
  Resources.fonts.medium = love.graphics.newFont(20)
  Resources.fonts.large = love.graphics.newFont(28)

  for _, role in ipairs(characters) do
    for _, key in ipairs({ "idleImage", "attackImage" }) do
      local imgPath = role[key]
      if exists(imgPath) and not Resources.images[imgPath] then
        local ok, img = pcall(love.graphics.newImage, imgPath)
        if ok then
          img:setFilter("linear", "linear")
          Resources.images[imgPath] = img
        end
      end
    end
  end
end

function Resources.get(path)
  return path and Resources.images[path] or nil
end

return Resources

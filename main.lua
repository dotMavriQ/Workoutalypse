local App = require('src.app')

local app

function love.load()
  love.graphics.setBackgroundColor(0.06, 0.07, 0.1)
  app = App.new()
end

function love.update(dt)
  app:update(dt)
end

function love.draw()
  app:draw()
end

function love.keypressed(key)
  app:keypressed(key)
end

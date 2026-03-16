local inbox = require 'inbox'
local pipe = require 'pipe'
local qt = require 'qt6'

local msg = inbox:receive()
local pi = pipe.read_stream.new()
pi:assign(msg.pipe)
local data = byte_span.new(0)
while pcall(function()
    local buf = byte_span.new(4096)
    local nread = pi:read_some(buf)
    data = byte_span.append(data, buf:first(nread))
end) do end
msg.send_to:send(qt.decode_image(data))

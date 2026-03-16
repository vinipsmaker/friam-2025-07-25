local stream = require 'stream'
local inbox = require 'inbox'
local pipe = require 'pipe'

local function get(in_)
    local pi = pipe.read_stream.new()
    pi:assign(in_)
    local buf = byte_span.new(4096)
    local contents = byte_span.new(0)
    while pcall(function()
        local nread = pi:read_some(buf)
        contents = byte_span.append(contents, buf:first(nread))
    end) do end
    return contents
end

while true do
    local msg = inbox:receive()
    local res = get(msg.in_)
    res:inplace_lower()
    res = byte_span.append('>', res)

    local po = pipe.write_stream.new()
    po:assign(msg.out)
    stream.write_all(po, res)
    po:close()
end

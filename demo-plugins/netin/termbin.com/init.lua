local stream = require 'stream'
local inbox = require 'inbox'
local pipe = require 'pipe'
local ip = require 'ip'

local url = 'https://termbin.com/expl'

local function get()
    -- ambient authority
    local sock = ip.tcp.dial('termbin.com:80')
    stream.write_all(
        sock,
        'GET /expl HTTP/1.0\r\n' ..
        'Host: termbin.com\r\n' ..
        '\r\n')

    local scanner = stream.scanner.new{
        stream = sock,
        record_separator = '\r\n',
    }

    while true do
        local line = scanner:get_line()
        if tostring(line) .. tostring(scanner.record_terminator) == '\r\n' then
            scanner:remove_line()
            break
        end
    end

    local contents = scanner:buffer()
    while pcall(function()
        local buf = byte_span.new(4096)
        local nread = sock:read_some(buf)
        contents = byte_span.append(contents, buf:first(nread))
    end) do end
    return contents
end

while true do
    local msg = inbox:receive()
    local po = pipe.write_stream.new()
    po:assign(msg.send_to)
    stream.write_all(po, get())
    po:close()
end

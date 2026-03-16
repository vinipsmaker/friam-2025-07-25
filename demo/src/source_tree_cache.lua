local serial_port = require 'serial_port'
local stream = require 'stream'
local fs = require 'filesystem'

function source_tree_cache(path)
    if fs.is_directory(path) then
        local ret = {}
        for e in fs.directory_iterator(path) do
            ret[e.path.filename] = source_tree_cache(e.path)
        end
        return ret
    end

    local f = serial_port.new()
    f:assign(fs.open(path, {'read_only'}))
    local buf = byte_span.new(fs.file_size(path))
    stream.read_all(f, buf)
    f:close()
    return tostring(buf)
end

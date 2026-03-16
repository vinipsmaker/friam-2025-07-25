local easybox = require 'easybox'
local stream = require 'stream'
local pipe = require 'pipe'
local fs = require 'filesystem'

local source_tree_cache = require '../source_tree_cache'.source_tree_cache
local dirs = require '../dirs'

local simpleplugin = { path = dirs.plugins / 'plugin' }

simpleplugin.source_tree_cache = source_tree_cache(simpleplugin.path)
simpleplugin.channel = easybox.new{
    module = fs.path.new('/init.lua'),
    source_tree_cache = simpleplugin.source_tree_cache,
}

function on_qml_loaded(button, text_area)
    button['clicked()'] = function() spawn(function()
        local api, po = pipe.pair()
        local pi, apo = pipe.pair()
        api = api:release()
        apo = apo:release()
        simpleplugin.channel:send{ in_ = api, out = apo }
        api:close()
        apo:close()
        spawn(function() pcall(function()
            stream.write_all(po, text_area.text)
            po:close()
        end) end):detach()
        local contents = ''
        while pcall(function()
            local buf = byte_span.new(4096)
            local nread = pi:read_some(buf)
            contents = byte_span.append(contents, buf:first(nread))
        end) do end
        text_area.text = tostring(contents)
    end):detach() end
end

local libc_service = require 'libc_service'
local easybox = require 'easybox'
local pipe = require 'pipe'
local fs = require 'filesystem'
local ip = require 'ip'

local source_tree_cache = require '../source_tree_cache'.source_tree_cache
local dirs = require '../dirs'

local netplugins = {}

for e in fs.directory_iterator(dirs.plugins / 'netin') do
    netplugins[#netplugins + 1] = {
        path = e.path, source_tree_cache = source_tree_cache(e.path)
    }
end
netplugins = { netplugins[1] }

for _, netplugin in pairs(netplugins) do
    local master, slave = libc_service.new()
    spawn(function() pcall(function()
        local authorized_host
        local handlers = {
            getaddrinfo = function(master)
                local host, port, proto = master:arguments()
                if host ~= netplugin.path.filename then
                    master:use_slave_credentials()
                    return
                end
                local entry = ip.tcp.get_address_info(host, port)[1]
                authorized_host = entry.address
                master:send{entry.address, entry.port}
            end,
            connect_inet = function(master)
                local addr, port = master:arguments()
                local fd = master:descriptors()
                if
                    addr ~= authorized_host or
                    not fd:is_socket('inet', 'stream', 'tcp')
                then
                    fd:close()
                    master:use_slave_credentials()
                    return
                end
                local sock = ip.tcp.socket.new()
                sock:assign('v4', fd)
                sock:connect(addr, port)
                sock:close()
                master:send(0)
            end,
            connect_inet6 = function(master)
                local addr, port = master:arguments()
                local fd = master:descriptors()
                if
                    addr ~= authorized_host or
                    not fd:is_socket('inet6', 'stream', 'tcp')
                then
                    fd:close()
                    master:use_slave_credentials()
                    return
                end
                local sock = ip.tcp.socket.new()
                sock:assign('v6', fd)
                sock:connect(addr, port)
                sock:close()
                master:send(0)
            end,
        }
        while true do
            master:receive()
            if handlers[master.function_] then
                handlers[master.function_](master)
            else
                master:use_slave_credentials()
            end
        end
    end) end):detach()
    netplugin.channel = easybox.new{
        module = fs.path.new('/init.lua'),
        source_tree_cache = netplugin.source_tree_cache,
        libc_service = slave,
    }
end

function on_qml_loaded(button, text_area)
    button.text = netplugins[1].path.filename
    button['clicked()'] = function() spawn(function()
        local pi, po = pipe.pair()
        po = po:release()
        netplugins[1].channel:send{ send_to = po }
        po:close()
        local contents = ''
        while pcall(function()
            local buf = byte_span.new(4096)
            local nread = pi:read_some(buf)
            contents = byte_span.append(contents, buf:first(nread))
        end) do end
        text_area.text = tostring(contents)
    end):detach() end
end

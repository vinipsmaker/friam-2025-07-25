local libc_service = require 'libc_service'
local easybox = require 'easybox'
local system = require 'system'
local inbox = require 'inbox'
local fs = require 'filesystem'
local qt = require 'qt6'

local qml = qt.load_qml('qrc:/main.qml')

qml.object['visibleChanged(bool)'] = function(visible)
    if not visible then
        spawn(function() system.exit() end):detach()
    end
end

qml.engine['quit()'] = function()
    spawn(function() system.exit() end):detach()
end

qml.object('show()')
qml.property.fileDialog('open()')

local function get_data_pipe()
    local p = qml.property.fileDialog.selectedFile
    p = string.sub(p, 1 + #'file://')
    return fs.open(fs.path.new(p), {'read_only'})
end

local master, slave = libc_service.new()

spawn(function() pcall(function()
    local access_paths = {
        ['/usr/lib'] = 0,
        ['/usr/lib/qt6/plugins'] = 0,
    }
    local handlers = {
        access = function(master)
            local path, amode = master:arguments()
            path = tostring(path)
            if access_paths[path] then
                master:send(access_paths[path])
            else
                master:use_slave_credentials()
            end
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

qml.property.fileDialog['accepted()'] = function()
    spawn(function()
        local sandbox = easybox.new{
            module = './sandbox',
            libc_service = slave,
        }
        sandbox:send{ pipe = get_data_pipe(), send_to = inbox }
        qml.property.img.image = qt.image_from_decode_result(inbox:receive())
    end):detach()
end

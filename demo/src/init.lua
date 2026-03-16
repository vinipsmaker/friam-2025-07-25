local system = require 'system'
local qt = require 'qt6'

local netplugins = require './netplugins'
local oplugins = require './oplugins'
local gpg = require './gpg'

local qml = qt.load_qml('qrc:/main.qml')

qml.object['visibleChanged(bool)'] = function(visible)
    if not visible then
        spawn(function() system.exit() end):detach()
    end
end

qml.engine['quit()'] = function()
    spawn(function() system.exit() end):detach()
end

qml.property.button['clicked()'] = function()
    spawn(function()
        qml.property.textArea.text = gpg.decrypt(qml.property.textArea.text)
    end):detach()
end

netplugins.on_qml_loaded(qml.property.button3, qml.property.textArea)
oplugins.on_qml_loaded(qml.property.button2, qml.property.textArea)
qml.object('show()')

local system = require 'system'
local fs = require 'filesystem'

plugins = fs.path.new(system.environment.HOME) / '.config' / 'demo'

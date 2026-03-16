local stream = require 'stream'
local system = require 'system'
local regex = require 'regex'
local pipe = require 'pipe'
local fs = require 'filesystem'

local env = system.environment
local gnupghome = fs.path.new(env.HOME) / '.config' / 'demo' / 'gpg'
env.GNUPGHOME = tostring(gnupghome)

if not fs.exists(gnupghome / 'pubring.kbx') then
    fs.create_directories(gnupghome)
    fs.chmod(gnupghome, fs.mode(7, 0, 0))
    system.spawn{
        program = 'gpg',
        arguments = {
            'gpg', '--batch',
            '--pinentry-mode', 'loopback',
            '--passphrase', '',
            '--quick-generate-key', 'me <me@localhost>',
            'rsa4096', 'sign,cert', '0',
        },
        environment = env,
        stdout = 'share',
        stderr = 'share',
    }:wait()

    local pi, po = pipe.pair()
    po = po:release()
    system.spawn{
        program = 'gpg',
        arguments = {
            'gpg', '--list-keys', '--with-subkey-fingerprints'
        },
        environment = env,
        stdout = po,
        stderr = 'share',
    }
    pi = stream.scanner.new{
        stream = pi,
        field_separator = regex.new{
            pattern = '[[:space:]]+',
            grammar = 'extended',
        },
        trim_record = true,
    }
    local fingerprint
    while true do
        if tostring(pi:get_line()[1]) == 'pub' then
            fingerprint = tostring(pi:get_line()[1])
            break
        end
    end

    system.spawn{
        program = 'gpg',
        arguments = {
            'gpg', '--batch',
            '--pinentry-mode', 'loopback',
            '--passphrase', '',
            '--quick-add-key', fingerprint,
            'rsa4096', 'encrypt', '0',
        },
        environment = env,
        stdout = 'share',
        stderr = 'share',
    }:wait()
end

function decrypt(text)
    local gpi, po = pipe.pair()
    local pi, gpo = pipe.pair()
    gpi = gpi:release()
    gpo = gpo:release()
    local p = system.spawn{
        program = 'gpg',
        arguments = { 'gpg', '--decrypt' },
        environment = env,
        stdin = gpi,
        stdout = gpo,
    }
    gpi:close()
    gpo:close()
    spawn(function()
        stream.write_all(po, text)
        po:close()
    end):detach()
    local decrypted = ''
    local f = spawn(function() pcall(function()
        local buf = byte_span.new(4096)
        local nread = pi:read_some(buf)
        decrypted = byte_span.append(decrypted, buf:first(nread))
    end) end)
    p:wait()
    pcall(function() f:wait() end)
    return tostring(decrypted)
end

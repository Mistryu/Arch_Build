-- Update every installed Mason tool (language servers, formatters, linters)
-- to its newest version, then quit. Run by `sysup` as:
--   nvim --headless "+Lazy! sync" "+luafile .../mason-update.lua"
-- Same as opening :Mason and pressing U, without a window.

local function say(msg) io.stdout:write(msg .. "\n") end

require("lazy").load({ plugins = { "mason.nvim" } })
local reg = require("mason-registry")

-- Never hang the update: give up after 10 minutes.
vim.defer_fn(function() say("Mason: timed out"); vim.cmd("qall!") end, 600000)

reg.refresh(function()
    local pending = 0
    local function done()
        pending = pending - 1
        if pending == 0 then vim.cmd("qall!") end
    end
    for _, pkg in ipairs(reg.get_installed_packages()) do
        local have, newest = pkg:get_installed_version(), pkg:get_latest_version()
        if have and newest and have ~= newest then
            pending = pending + 1
            say(("%s %s -> %s"):format(pkg.name, have, newest))
            pkg:install({ version = newest }, function(ok, err)
                if not ok then say(("%s failed: %s"):format(pkg.name, tostring(err))) end
                done()
            end)
        end
    end
    if pending == 0 then
        say("Mason: all tools up to date")
        vim.cmd("qall!")
    end
end)

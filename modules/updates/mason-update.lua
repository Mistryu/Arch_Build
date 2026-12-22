-- Update every installed Mason tool (language servers, formatters, linters)
-- to its newest version, then quit. Run by `sysup` as:
--   nvim --headless "+Lazy! sync" "+luafile .../mason-update.lua"
-- Same as opening :Mason and pressing U, without a window.

local function say(msg) io.stdout:write(msg .. "\n") end

-- Quit from anywhere. Mason calls our callbacks from its background loop,
-- where Neovim refuses commands like :qall (error E5560, invisible here):
-- vim.schedule runs the quit on the main loop instead. Without it the update
-- always sat until the 10-minute timeout.
local function quit() vim.schedule(function() vim.cmd("qall!") end) end

-- Never hang the update: give up after 10 minutes. Armed FIRST, so it also
-- covers everything below (loading Mason, the registry download).
vim.defer_fn(function() say("Mason: timed out"); vim.cmd("qall!") end, 600000)

-- If Mason can't even be loaded (plugin missing, broken install), say so and
-- quit at once instead of leaving a headless nvim running forever.
local ok, reg = pcall(function()
    require("lazy").load({ plugins = { "mason.nvim" } })
    return require("mason-registry")
end)
if not ok then
    say("Mason: could not load (" .. tostring(reg) .. ")")
    vim.cmd("qall!")
    return
end

reg.refresh(function()
    local pending = 0
    local function done()
        pending = pending - 1
        if pending == 0 then quit() end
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
        quit()
    end
end)

--[[
    Defines helper functions to find the draw.io executable on the system.
    These functions take into account the OS.
--]]


local Xvfb = require('./drawio_xvfb')


local Paths = {}


--- Find the draw.io executable in several default places, based on the OS.
-- @return string|nil: A path that works (invocation was successful), or nil.
function Paths.find_default_path()
    -- TODO: can we use `which` or something similar, to search for the
    -- executable if it exists on the PATH? We do not have access to `which`
    -- directly from Lua (not in os, nor pandoc, nor quarto libs).
    -- But we can invoke it as a command-line tool, or simulate its functioning
    -- by looping through all directories in PATH.

    if pandoc.system.os == 'darwin' then
        return Paths.find_drawio_path_macos()
    elseif pandoc.system.os == 'mingw32' then
        return Paths.find_drawio_path_windows()
    else
        -- Assume Linux?
        return Paths.find_drawio_path_linux()
    end
end


function Paths.find_drawio_path_macos()
    local paths = {
        "/Applications/draw.io.app/Contents/MacOS/draw.io",
        "~/Applications/draw.io.app/Contents/MacOS/draw.io",
        "~/bin/drawio",
        "~/bin/draw.io",
        "/bin/drawio",
        "/bin/draw.io",
        "/usr/bin/drawio",
        "/usr/bin/draw.io",
        "/usr/local/bin/drawio",
        "/usr/local/bin/draw.io",
        "/opt/drawio/drawio",
        "/opt/drawio/draw.io",
        "/snap/bin/drawio",
    }

    for _, path in pairs(paths) do
        if Paths.check_path(path) then
            return path
        end
    end

    -- No suitable path found...
    return nil
end


function Paths.find_drawio_path_linux()
    local paths = {
        "/bin/drawio",
        "/bin/draw.io",
        "/usr/bin/drawio",
        "/usr/bin/draw.io",
        "/usr/local/bin/drawio",
        "/usr/local/bin/draw.io",
        "/opt/drawio/drawio",
        "/opt/drawio/draw.io",
    }

    for _, path in pairs(paths) do
        if Paths.check_path(path) then
            return path
        end
    end

    -- No suitable path found...
    return nil
end


function Paths.find_drawio_path_windows()
    -- TODO
    return "drawio.exe"
end


--- Check that a candidate path for draw.io effectively works, by invoking it.
-- @param path string: The candidate path to test, usually an absolute path.
-- @return bool: Whether this path corresponds to an executable file; note that
--   it does not check whether this is truly a draw.io binary...
function Paths.check_path(path)
    quarto.log.debug("[drawio] Trying", path, "...")
    local args = {
        "--version",
        -- --no-sandbox is required if running as root, which is often the
        -- case in CI/CD
        "--no-sandbox",
    }
    local status, err = pcall(function() pandoc.pipe(path, args, "") end)
    quarto.log.debug(
        "[drawio] Result of calling ", path, "--version :",
        status and "success" or "error"
        -- TODO: can we provide more details about the error?
        --   `err` does not seem to be useful...
    )
    return status
end


return Paths

--[[
    Functions that encapsulate the call to draw.io in a virtual screen.

    This is necessary, in particular, when **quarto-drawio** is used in a
    "headless environment", such as a Docker container, a CI/CD environment,
    or even a remote SSH connection (without X forwarding).

    Being an Electron application, draw.io always requires a screen, even if
    the screen is not useful. In Unix environments, the `xvfb` tool can be
    used to simulate a screen (virtual framebuffer).
--]]


local Xvfb = {}


--- Check that a display is available.
-- This is mainly thought for Linux systems; on Windows and macOS, the notion
-- of headless is a bit different.
-- @param options Options: The instance of options, used to check whether the
--   user wants to override xvfb.
-- @return bool: True if the display was detected; false otherwise.
function Xvfb.check_display(options)
    -- Check if the user has set an override value in the Options.
    -- It can be `true` (to force usage), or `false` (to force ignoring it);
    -- or `nil` to indicate that the user wants an automatic detection.
    if options.use_xvfb ~= nil then
        quarto.log.debug(
            "[drawio] Override option draw.io-use-xvfb found:",
            options.use_xvfb
        )
        return options.use_xvfb
    end

    if pandoc.system.os == "mingw32" then
        -- Windows should always have a display, I believe?
        -- I do not know how to check that a graphical server is available.
        -- In addition, the `xvfb` tool is not even available on Windows...
        return true
    elseif pandoc.system.os == "darwin" then
        -- macOS usually has a display, but in some cases (e.g., SSH connection)
        -- it might not be available. Contrary to Linux, macOS does not use
        -- the `DISPLAY` environment variable.
        -- The `xrandr` could potentially be used, but it only works with X11
        -- screens (not native OSX screens), which means that it will launch
        -- XQuartz, which can hang up indefinitely... So, not a good idea.
        return true
    else
        -- On Linux and other Unix-related systems, checking the `DISPLAY`
        -- environment variable is usually sufficient. Otherwise, the `xrandr`
        -- tool could be used, if it is installed. But I do not see a case in
        -- which `xrandr` would detect a screen without `DISPLAY` being set...
        local env = pandoc.system.environment()
        local display = env and env["DISPLAY"]
        return display ~= nil
    end
end


--- Encapsulate a draw.io invocation in a `xvfb-run` command.
-- @param command string: Path to the draw.io executable.
-- @param command_args table: The list of arguments to pass to draw.io.
-- @return string,table: The path to `xvfb-run` (i.e., the new command to run),
--   and the new list of arguments to pass, including the path to draw.io, the
--   previous list of arguments, and new headless-related arguments (Electron).
function Xvfb.encapsulate_call(command, command_args)
    local exe = "xvfb-run"

    -- Check that xvfb-run can be launched
    local status, err = pcall(function() pandoc.pipe(exe, { "--help" }, "") end)
    if not status then
        quarto.log.error(
            "[drawio] Could not start",
            exe,
            "\nA headless environment was detected; draw.io requires xvfb-run",
            "in this case, but xvfb-run was not found. Please install xvfb; or",
            "if this is a false alert and xvfb-run should not be used, set the",
            "drawio.use-xvfb option to false."
        )
        assert(false)
    end

    -- Pass the original binary as one of the arguments to the new `xvfb-run` command
    table.insert(command_args, 1, "--auto-servernum")
    table.insert(command_args, 2, command)
    -- Pass a few Electron arguments to draw.io; they must go after the last
    -- argument, otherwise draw.io mistakes them for input files.
    table.insert(command_args, "--disable-gpu")
    table.insert(command_args, "--no-sandbox")

    return exe, command_args
end


return Xvfb

--[[
    Defines the **quarto-drawio** shortcodes.
-- ]]


local Options = require("./drawio_options")
local Xvfb = require("./drawio_xvfb")


--- The shortcode function, invoked when using a shortcode in the qmd document.
-- @param args: The mandatory arguments.
-- @param kwargs: The optional keyworded arguments.
-- @param meta: The document metadata.
-- @return pandoc: A pandoc element representing the produced image.
local function quarto_drawio_shortcode(args, kwargs, meta)
    local opts = Options:new{}
    opts:merge(meta, kwargs)
    local command, command_args = opts:generate_command()

    local diagram = pandoc.utils.stringify(args[1])
    quarto.log.debug("[drawio] Input diagram: ", diagram)
    table.insert(command_args, "--output")

    -- FIXME: create the correct name and use the Quarto folder
    local output_filepath = "test" .. "." .. opts.format
    table.insert(command_args, output_filepath)
    table.insert(command_args, diagram)

    if not Xvfb.check_display(opts) then
        quarto.log.debug("[drawio] Headless environment detected, using xvfb...")
        command, command_args = Xvfb.encapsulate_call(command, command_args)
    end

    quarto.log.debug("[drawio] Rendering diagram: ", command, command_args)
    local output = pandoc.pipe(command, command_args, "")
    -- TODO: check there was no error in output

    local caption = ""
    local title = nil
    local attributes = nil

    return pandoc.Image(caption, output_filepath, title, attributes)
end


return {
    ['drawio'] = quarto_drawio_shortcode
}

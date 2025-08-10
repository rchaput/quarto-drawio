--[[
    Defines the **quarto-drawio** shortcodes.
-- ]]


--- The shortcode function, invoked when using a shortcode in the qmd document.
-- @param args: The mandatory arguments.
-- @param kwargs: The optional keyworded arguments.
-- @param meta: The document metadata.
-- @return pandoc: A pandoc element representing the produced image.
local function quarto_drawio_shortcode(args, kwargs, meta)
    local command = "draw.io"
    local command_args = {
        "--export",
        "--format",
        "pdf",
    }

    local diagram = pandoc.utils.stringify(args[1])
    quarto.log.debug("[drawio] Input diagram: ", diagram)
    table.insert(command_args, "--output")
    local output_filepath = "test.pdf"
    table.insert(command_args, output_filepath)
    table.insert(command_args, diagram)
 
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

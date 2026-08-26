--[[
    Defines the **quarto-drawio** shortcodes.
-- ]]


local Options = require("./drawio_options")
local Xvfb = require("./drawio_xvfb")


--- Generate the path to the output file
---@param opts Options: The options to use when rendering this diagram.
---@param input_filename string: The name of the input diagram.
---@return string: The desired path to the output file.
local function generate_output_filepath(opts, input_filename)
    local directory = opts.output_directory or "drawio_files"
    -- Create the directory and its parents if necessary; draw.io cannot
    -- render a diagram to a non-existing directory.
    pandoc.system.make_directory(directory, true)

    -- Get the filename without the extension of the input diagram. This makes
    -- a suitable base for the output name (easy to recognize for the user).
    local filename, _ = pandoc.path.split_extension(input_filename)
    -- Also remove the directories; we only want the basename.
    filename = pandoc.path.filename(filename)

    -- Append the page index or range if they are specified. This makes several
    -- renders from the same input diagram distinguishable, e.g., file_1.png,
    -- file_2.png, etc.
    if opts.page_index then
        filename = filename .. "_" .. tostring(opts.page_index)
    elseif opts.page_range then
        filename = filename .. "_" .. tostring(opts.page_range)
    end

    -- The file extension is simply the desired format (pdf, png, jpg, svg).
    filename = filename .. "." .. opts.format
    return pandoc.path.join({ directory, filename })
end


--- Encode an output image as base64 to integrate it within the document.
--- This way ensures that the image will always be present whatever the document
--- output format, because it will be directly part of it. However, it makes the
--- document significantly larger, and does not allow for caching mechanisms.
---@param filepath string: The path to the image to encode.
---@return string The base64 encoding of the image.
local function encode_image(filepath)
    local file = io.open(filepath, "rb")
    if file == nil then
        quarto.log.error("[drawio] Could not read file", filepath)
        assert(false)
        return
    end
    local content = file:read("*all")
    file:close()
    return quarto.base64.encode(content)
end


local function embed_image_base64(encoded_image, opts)
    local mediatype
    if opts.format == "png" then
        mediatype = "image/png"
    elseif opts.format == "jpeg" then
        mediatype = "image/jpg"
    elseif opts.format == "svg" then
        mediatype = "image/svg+xml"
    elseif opts.format == "pdf" then
        mediatype = "application/pdf"
    else
        quarto.log.error(
            "[drawio] Cannot determine mediatype of unrecognized format:",
            opts.format
        )
        assert(false)
    end
    return "data:" .. mediatype .. ";base64," .. encoded_image
end


--- Resolve the path to an input diagram, and make sure it exists.
--
-- Quarto does not invoke shortcodes with a consistent working directory.
-- Multi-file formats (the HTML book) render each chapter from the chapter's
-- own directory, whereas single-file formats (PDF, Word) merge every chapter
-- into one document rendered from the project root. A relative path that works
-- for one therefore breaks for the other, and the chapter a shortcode came
-- from cannot be recovered at that point (`quarto.doc.file_metadata().file` is
-- still nil when shortcodes are expanded).
--
-- We accept both spellings: the path is first resolved against the working
-- directory -- the historical behaviour, and the only one that makes sense
-- outside of a project -- then against the project directory, which is stable
-- across formats and is the form to prefer inside a Quarto project.
---@param diagram string: The path to the diagram, as written in the shortcode.
---@return string: A path to an existing file, usable from the current directory.
local function resolve_input_filepath(diagram)
    local candidates = { diagram }
    if not pandoc.path.is_absolute(diagram) then
        local project_directory = quarto.project and quarto.project.directory
        if project_directory ~= nil then
            table.insert(candidates, pandoc.path.join({ project_directory, diagram }))
        end
    end

    for _, candidate in ipairs(candidates) do
        local file = io.open(candidate, "r")
        if file ~= nil then
            file:close()
            return candidate
        end
    end

    quarto.log.error(
        "[drawio] Could not find the input diagram:", diagram,
        "\nWorking directory:", pandoc.system.get_working_directory(),
        "\nTried: " .. table.concat(candidates, ", ")
    )
    assert(false)
end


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

    local input_filepath = resolve_input_filepath(diagram)
    quarto.log.debug("[drawio] Input filepath =", input_filepath)

    local output_filepath = generate_output_filepath(opts, diagram)
    quarto.log.debug("[drawio] Output filepath =", output_filepath)
    table.insert(command_args, "--output")
    table.insert(command_args, output_filepath)
    table.insert(command_args, input_filepath)

    if not Xvfb.check_display(opts) then
        quarto.log.debug("[drawio] Headless environment detected, using xvfb...")
        command, command_args = Xvfb.encapsulate_call(command, command_args)
    end

    quarto.log.debug("[drawio] Rendering diagram: ", command, command_args)
    local output = pandoc.pipe(command, command_args, "")
    -- TODO: check there was no error in output

    local source = output_filepath
    if opts.output_directory == nil then
        -- Embed the image as base64 directly within the document, rather than
        -- pointing at a file.
        local encoded_image = encode_image(output_filepath)
        source = embed_image_base64(encoded_image, opts)
    end

    local caption = ""
    local title = nil
    local attributes = nil

    return pandoc.Image(caption, source, title, attributes)
end


return {
    ['drawio'] = quarto_drawio_shortcode
}

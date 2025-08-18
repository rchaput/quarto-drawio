--[[
    Defines default options for the **quarto-drawio** extension, and how to
    merge them with the document's metadata and shortcode arguments.
--]]


local Paths = require("./drawio_paths")


local Options = {

    -- The path to the draw.io executable. quarto-drawio will try to find it
    -- if unspecified.
    drawio_path = nil,

    -- Additional options to pass to the draw.io executable. It is recommended
    -- to use the available options first, but can be useful otherwise.
    drawio_opts = {},

    -- The format to use for rendering. Accepted values: pdf, png, jpg, svg.
    format = "pdf",

    -- The output quality; only useful when format is JPG.
    quality = 90,

    -- Whether to crop the image.
    crop = false,

    -- Whether to set the background transparent; only useful when the format
    -- is PNG.
    transparent = false,

    -- The size of the border around the image. A border of 0 is equivalent to
    -- no border.
    border = 0,

    -- The diagram scale.
    scale = nil,

    -- The diagram width.
    width = nil,

    -- The diagram height.
    height = nil,

    -- The specific page to render, if the diagram contains multiple pages.
    page_index = nil,

    -- The list of pages to render, if the diagram contains multiple pages;
    -- this only works when the format is PDF. It should be specified as
    -- "from..to", e.g., 2..4
    page_range = nil,

    -- Special option to override the use (or not) of Xvfb; @see drawio_xvfb.lua
    use_xvfb = nil,

    -- Directory to put the rendered figures in
    output_directory = nil,
}


-- Constructor for the Options class.
-- @param object Specific values to set, or an empty table.
-- @return Options An instance of Options.
function Options:new(object)
    setmetatable(object, self)
    self.__index = self
    return object
end


-- Helper method to parse an option from a shortcode.
-- The problem is that shortcodes always return an Inlines{}, even when the
-- option is not set.
-- @param option pandoc.Inlines The option obtained from a shortcode kwargs.
-- @return nil|pandoc.Inlines The parsed option if non-empty, or nil.
function Options.getOptionOrNil(option)
    if option == pandoc.Inlines{} then
        return nil
    else
        return option
    end
end


-- Helper method to convert a string to boolean.
-- @param value The string to convert.
-- @return bool True if the string corresponds to "true" (case-insensitive).
function Options.toboolean(value)
    return value and string.lower(value) == "true"
end


-- Merge options set at different levels before rendering a diagram.
--
-- Options are considered in the following order:
-- - "local" options, set at the shortcode level;
-- - "global" options, set at the metadata level;
-- - "default" options, set in the quarto-drawio code.
-- @param meta_options The document metadata
-- @param local_options The shortcode list of keyworded-arguments
-- @return The instance of Options, whose values correspond to desired options.
function Options:merge(meta_options, local_options)
    -- Helper table to iterate over possible options in metadata and shortcode.
    -- For some options, it might not really make sense to set them in metadata
    -- (e.g., "page-index", "page-range"). But it is easier to treat them all
    -- the same. Worst case: nobody uses this parameter in metadata.
    local arguments_to_attributes = {
        ["drawio-path"] = "drawio_path",
        ["format"] = "format",
        ["quality"] = "quality",
        ["crop"] = "crop",
        ["transparent"] = "transparent",
        ["border"] = "border",
        ["scale"] = "scale",
        ["width"] = "width",
        ["height"] = "height",
        ["page-index"] = "page_index",
        ["page-range"] = "page_range",
        ["use-xvfb"] = "use_xvfb",
        ["output-directory"] = "output_directory",
    }

    -- We are only interested in the metadata contained in the `drawio` block.
    meta_options = meta_options and meta_options.drawio or {}

    -- Loop over the possible options, check if they exist in local options,
    -- or in metadata, and set them if necessary.
    -- Note that we do not really need to convert to the appropriate type,
    -- because they will be transformed to string anyway when invoking draw.io.
    for option_key, attr_name in pairs(arguments_to_attributes) do
        -- The shortcode options always return an Inlines, even when not set;
        -- our helper function returns nil in such cases.
        local value = Options.getOptionOrNil(local_options[option_key])
        -- But the metadata options already returns nil when not set.
        value = value or meta_options[option_key]

        -- We now have either nil or an Inlines, that we must stringify.
        if value ~= nil then
            value = pandoc.utils.stringify(value)
            self[attr_name] = value
        end
    end

    return self
end


-- Generate the command to execute based on the options.
-- @return string,table The path to the draw.io executable, and the table of 
--   arguments to pass when invoking.
function Options:generate_command()
    -- Path to the executable
    local exe = self:find_drawio_path()

    local opts = { "--export" }
    -- TODO: add drawio_opts

    -- Border
    if self.border ~= nil then
        table.insert(opts, "--border")
        table.insert(opts, self.border)
    end
    -- Scale
    if self.scale ~= nil then
        table.insert(opts, "--scale")
        table.insert(opts, self.scale)
    end
    -- Width
    if self.width ~= nil then
        table.insert(opts, "--width")
        table.insert(opts, self.width)
    end
    -- Height
    if self.height ~= nil then
        table.insert(opts, "--height")
        table.insert(opts, self.height)
    end
    -- Page index
    if self.page_index ~= nil then
        table.insert(opts, "--page-index")
        table.insert(opts, self.page_index)
    end

    if self.format == "pdf" then
        opts = self:generate_command_pdf(opts)
    elseif self.format == "png" then
        opts = self:generate_command_png(opts)
    elseif self.format == "jpg" then
        opts = self:generate_command_jpg(opts)
    elseif self.format == "svg" then
        opts = self:generate_command_svg(opts)
    else
        quarto.log.error(
            "[drawio] Unknown requested format in quarto-drawio:",
            self.format,
            "\nAccepted values are: pdf, png, jpg, svg."
        )
        return nil, nil
    end

    return exe, opts
end


function Options:generate_command_pdf(opts)
    table.insert(opts, "--format")
    table.insert(opts, "pdf")

    -- Crop
    if Options.toboolean(self.crop) then
        table.insert(opts, "--crop")
    end
    -- Page range
    if self.page_range ~= nil then
        table.insert(opts, "--page-range")
        table.insert(opts, self.page_range)
    end

    return opts
end


function Options:generate_command_png(opts)
    table.insert(opts, "--format")
    table.insert(opts, "png")

    -- Transparent
    if self.transparent then
        table.insert(opts, "--transparent")
    end

    return opts
end


function Options:generate_command_jpg(opts)
    table.insert(opts, "--format")
    table.insert(opts, "jpg")

    -- Quality
    if self.quality ~= nil then
        table.insert(opts, "--quality")
        table.insert(opts, self.quality)
    end

    return opts
end


function Options:generate_command_svg(opts)
    table.insert(opts, "--format")
    table.insert(opts, "svg")

    -- Embed images and fonts
    table.insert(opts, "--embed-svg-images")
    table.insert(opts, "--embed-svg-fonts")
    table.insert(opts, "true")

    return opts
end


-- Try to find draw.io on the system
function Options:find_drawio_path()
    if self.drawio_path ~= nil then
        -- The path was set either by the user, or by a previous call
        return self.drawio_path
    else
        -- The path was not set, so let's try to find a sane default based on the OS
        local path = Paths.find_default_path()
        if path == nil then
            quarto.log.error(
                "[drawio] Could not find the draw.io executable!",
                "Please set `drawio-path` in the options."
            )
            assert(false)
        end
        -- Memorize the found path so next calls will be faster.
        -- We set it in the metatable directly rather than the instance, so
        -- that new instances of Options will have this value.
        Options.drawio_path = path
        return path
    end
end


return Options

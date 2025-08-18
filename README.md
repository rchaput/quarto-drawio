# Quarto-drawio Extension For Quarto

Author: Remy Chaput

**quarto-drawio** allows you to render and include draw.io diagrams within
your Quarto documents.

## Installing

Simply type in a terminal (at the root of your Quarto project):

```bash
quarto add rchaput/quarto-drawio
```

You will also need to have [draw.io](https://www.drawio.com/) installed on your
system; download it [here](https://get.diagrams.net/).

This will install the extension under the `_extensions` subdirectory.
If you're using version control, you will want to check in this directory.

## Using

Simply place a `drawio` shortcode where you want the image to appear, as such:

```quarto
{{< drawio path/to/input.drawio >}}
```

### Options

You might also specify some options; they can be set either:

- inside the shortcode: 

```quarto
{{< drawio diagram.drawio option1=value1 option2=value2 >}}
```

- or in the metadata:

```yaml
---
drawio:
  option1: value1
  option2: value2
---
```

You can also mix both, for example to set some common options in the metadata
and other diagram-specific options in the shortcode, in particular when you
have many diagrams.

Here is the list of all options. Most of them are directly taken from the
draw.io executable; some of them are specific to **quarto-drawio**. You can
also refer to [drawio_options.lua](_extensions/quarto-drawio/drawio_options.lua)
for details.

- `drawio-path`: The path to the draw.io executable. Usually automatically 
  determined by **quarto-drawio**, but can be necessary in some non-standard 
  setups.

- `format`: The desired format for the rendered diagram. By default, `pdf`.
  Accepted values: `pdf`, `png`, `jpg`, `svg`.

- `quality`: An integer between 0 and 100 to control the quality of a JPG image.

- `crop`: A boolean indicating whether to crop the diagram.

- `transparent`: A boolean indicating whether to use a transparent background
  in a PNG image.

- `border`: An integer indicating the size of the border around the diagram.
  By default, 0.

- `scale`: A number indicating the scale of the output diagram.

- `width`, `height`: Integers indicating the desired size of the output diagram.

- `page-index`: An integer indicating which page to render, when the diagram
  contains several pages. A PDF will by default render all pages; other formats
  are not capable of this and will default to the first page.

- `page-range`: The range of pages to render, when the diagram contains several
  pages and the format is PDF. The expected value has the form: `start..end`,
  such as `3..5`.

- `use-xvfb`: A boolean indicating whether to use the `xvfb` for a virtual
  framebuffer in headless environments. Usually, **quarto-drawio** should
  automatically detect this. You can set it to `false` on your machine, and
  `true` on a CI/CD pipeline if necessary.

- `output-directory`: Where to put the rendered diagrams. By default,
  **quarto-drawio** places them in a `drawio_files` folder, but then embeds
  the diagram as a base64 image, so you do not need to include this folder. If
  you'd like to control the folder, you can set this option.


## Example

Here is the source code for a minimal example: [example.qmd](example.qmd).


*DISCLAIMER*: this project is not affiliated with Quarto nor draw.io.

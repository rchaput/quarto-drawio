This test checks that adding a PNG image to an HTML output file works.

The output directory for diagrams is manually set to a custom one.
This adds one step to bundle the result
(`zip -r input.zip input.html input_files drawio_files`), but avoids relying
on Quarto's internal mechanisms.

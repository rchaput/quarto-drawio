This test checks that adding a PNG image to an HTML output file works.

The output directory for diagrams is manually set to the one that quarto
will use; this simplify bundling the output 
(`zip -r input.zip input.html input_files`), but is not something reliable
nor that we can automate.

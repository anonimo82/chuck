# Raster file metadata

The `RasterIO` file metadata methods operate on single-image files. Writers create a new destination in the same format as the source. They re-encode the image and preserve compatible metadata through the format encoder.

- `readProfile(path, kind, bytes)` reads an EXIF (`0`), IPTC (`1`) or XMP (`2`) profile as bytes from JPEG, TIFF or PNG. Pass an empty array to query the size, then pass an array of that exact size. A missing profile returns `0` and an error returns `-1`.
- `writeProfile(source, destination, kind, bytes)` replaces the selected profile in a copy of a JPEG file. Pass an empty array to remove it. Supply format-valid profile data with byte values in `0–255` and length at most 65,000. The API works with raw profiles.
- `fileResolution(path, result)` fills a three-element float array with horizontal resolution, vertical resolution and units. Units are `0` for unspecified, `1` for pixels per inch and `2` for pixels per centimetre. `writeFileResolution(source, destination, x, y, units)` accepts units `1` or `2` and preserves pixel dimensions. Representable resolution and units depend on the format.
- `fileOrientation(path)` returns the orientation tag (`1–8`), `0` when undefined or `-1` on error. `autoOrientFile(source, destination)` applies the stored orientation to the pixels and sets the output orientation to top-left.

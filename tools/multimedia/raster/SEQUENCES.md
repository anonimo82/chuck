# Raster sequences

`RasterSequence` is part of the `RasterIO` chugin. It loads and saves multipage TIFF and animated GIF. Each sequence holds up to 256 pages and 16,777,216 pixels across those pages.

```chuck
@import "RasterIO";
RasterSequence pages;
RasterImage image;
if(pages.load("input.tiff") && pages.page(0, image))
    <<< pages.count(), image.width(), image.height() >>>;
pages.save("output.tiff", 1);
```

`append(image, delayMs)` takes an independent copy of the raw RGBA image. `page(index, result)` copies a page into a `RasterImage`, using zero-based indices. `delayMs(index)` returns the frame delay or `-1` for an invalid index. `clear()` removes all stored pages. A failed load preserves the current sequence.

`save(path, compression)` creates a new file exclusively. For TIFF, compression is `0` for uncompressed or `1` for lossless ZIP. TIFF pages can have different dimensions. Page delay applies to GIF. GIF requires equally sized frames, delays in multiples of 10 ms and compression set to `0`. GIF input frames are coalesced to complete canvases. GIF output is subject to the format’s palette and binary transparency limits.

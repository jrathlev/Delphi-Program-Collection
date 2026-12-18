## SVG Explorer 2.3

### Utility to explore SVG Icons on disk

The program is based on the SVG Icon Explorer by 
[Ethea](https://www.ethea.it/docs/SVGIconImageList)
, a demo program from the [SVGIconImageList](https://github.com/EtheaDev/SVGIconImageList) package. The following changes and extensions have been implemented:
- **ShellTreeView** component used for directory selection
- **Image properties** are displayed for the selected image
- **Edit button** to start an SVG editor such as [Inkscape](https://inkscape.org/) for the selected image
- **Copying an image** as a bitmap to the clipboard 
- **PNG export** in selectable sizes using the functions of *SVGIconUtils*
- **Create icons** in selectable sizes from SVG images
- **SVG optimizing** by calling the external program [SvgCleaner](https://github.com/RazrFalcon/svgcleaner) to losslessly reduce the sizes of SVG images 
- **Extended context menu** to copy and paste of SVG image files
- **Localization** using [GnuGettext for Delphi](https://github.com/jrathlev/GnuGetText-for-Delphi)

The program supports three different selectable SVG graphics engines:
- **Delphi Image32**
- **Delphi Graphics32**
- **SVG Magic** 

The **installation** provides an option to add entries in the **context menus** of directories and SVG files

**Languages:** German, English, French, Italian and Spanish

**Acknowledgements:**  This program uses routines from the following sources
- **SVGIconImageList** package by [Ethea](https://ethea.it/componenti/svgiconimagelist/)
- **Graphics32** package  - [Homepage](https://graphics32.github.io)
- **Image32** library by [Angus Johnson](https://angusj.com/image32/Docs/_Body.htm)
- **SVG Magic** library by [Ethea](https://github.com/EtheaDev/SVGIconImageList)

[Application download ](https://www.rathlev-home.de/index-e.html?tools/convert-e.html)


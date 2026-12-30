package;

import openfl.display.Sprite;
import scenes.*;

/**
	All scenes, and how far from AIR's picture each may be.
**/
class Scenes
{
	public static inline var WIDTH:Int = 200;
	public static inline var HEIGHT:Int = 150;

	/**
		The share is the percentage of pixels that may differ from AIR's, and the patch the side of the largest square of
		them. Both are just above what a right drawing gives. A scene that is wrong gets no wider bounds but a fault, and
		the fault a scene of its own, since the rest of that scene isn't checked as long as it is there.
	**/
	public static var ALL:Array<Scene> = [
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "bevels",
			create: function() return new Bevels(),
			share: 0.02,
			patch: 1
		},
		{
			// Which pixel of a turned bitmap is the nearest, in single places
			name: "bitmap-fills",
			create: function() return new BitmapFills(),
			share: 0.1,
			patch: 1
		},
		{
			name: "bitmaps",
			create: function() return new Bitmaps(),
			share: 0,
			patch: 0
		},
		{
			name: "blend-modes",
			create: function() return new BlendModes(),
			share: 0,
			patch: 0
		},
		{
			name: "blurs",
			create: function() return new Blurs(),
			share: 0,
			patch: 0
		},
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "buttons",
			create: function() return new Buttons(),
			share: 0.02,
			patch: 1
		},
		{
			// AIR draws a cached object anew when it is turned, and OpenFL turns its bitmap
			name: "cache-as-bitmap",
			create: function() return new CacheAsBitmap(),
			share: 0.15,
			patch: 1
		},
		{
			name: "color-matrices",
			create: function() return new ColorMatrices(),
			share: 0,
			patch: 0,
			faults: [
				{
					renderers: ["OpenGL", "WebGL"],
					what: "An alpha that the matrix makes larger than 1 brightens the colors"
				}
			]
		},
		{
			name: "color-transforms",
			create: function() return new ColorTransforms(),
			share: 0,
			patch: 0
		},
		{
			name: "container-alpha",
			create: function() return new ContainerAlpha(),
			share: 0,
			patch: 0
		},
		{
			name: "convolution-edges",
			create: function() return new ConvolutionEdges(),
			share: 0,
			patch: 0,
			faults: [
				{
					renderers: ["OpenGL", "Cairo", "WebGL", "canvas"],
					what: "What a convolution adds around an object is made of clear pixels, and in AIR of those at the object's edges, or of the filter's color"
				}
			]
		},
		{
			name: "convolutions",
			create: function() return new Convolutions(),
			share: 0,
			patch: 0
		},
		{
			// Lines of one pixel are a little lighter or darker than AIR's
			name: "curves",
			create: function() return new Curves(),
			share: 0.25,
			patch: 2
		},
		{
			name: "displacement-maps",
			create: function() return new DisplacementMaps(),
			share: 0,
			patch: 0
		},
		{
			name: "drawings",
			create: function() return new Drawings(),
			share: 0,
			patch: 0
		},
		{
			name: "fills",
			create: function() return new Fills(),
			share: 0,
			patch: 0
		},
		{
			name: "filters-nested",
			create: function() return new FiltersNested(),
			share: 0,
			patch: 0
		},
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "filters-turned",
			create: function() return new FiltersTurned(),
			share: 0.2,
			patch: 1
		},
		{
			name: "focal-gradients",
			create: function() return new FocalGradients(),
			share: 0,
			patch: 0
		},
		{
			name: "focal-point-on-edge",
			create: function() return new FocalPointOnEdge(),
			share: 0.1,
			patch: 1,
			faults: [
				{
					renderers: ["OpenGL", "Cairo", "WebGL", "canvas"],
					what: "Nothing is drawn beyond a first color that is on the edge of the circle"
				}
			]
		},
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "graphics-data",
			create: function() return new GraphicsData(),
			share: 0.02,
			patch: 1
		},
		{
			name: "line-bitmap-edges",
			create: function() return new LineBitmapEdges(),
			share: 0,
			patch: 0,
			faults: [
				{
					renderers: ["WebGL", "canvas"],
					what: "A line ends where its bitmap ends"
				}
			]
		},
		{
			name: "line-caps",
			create: function() return new LineCaps(),
			share: 0,
			patch: 0
		},
		{
			// Single pixels at edges, and at those of a repeated bitmap
			name: "line-fills",
			create: function() return new LineFills(),
			share: 0.25,
			patch: 1
		},
		{
			name: "line-joints",
			create: function() return new LineJoints(),
			share: 0,
			patch: 0
		},
		{
			name: "line-scale-modes",
			create: function() return new LineScaleModes(),
			share: 0,
			patch: 0
		},
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "linear-gradients",
			create: function() return new LinearGradients(),
			share: 0.02,
			patch: 1
		},
		{
			name: "linear-light-gradients",
			create: function() return new LinearLightGradients(),
			share: 0.1,
			patch: 1,
			faults: [
				{
					renderers: ["OpenGL", "Cairo", "WebGL", "canvas"],
					what: "LINEAR_RGB is ignored, so the colors are mixed as with RGB"
				}
			]
		},
		{
			name: "mask-holes",
			create: function() return new MaskHoles(),
			share: 0.1,
			patch: 1,
			faults: [
				{
					renderers: ["OpenGL", "WebGL", "canvas"],
					what: "A mask has the holes that its shape has when it isn't one"
				}
			]
		},
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "masks",
			create: function() return new Masks(),
			share: 0.1,
			patch: 1
		},
		{
			name: "miter-limits",
			create: function() return new MiterLimits(),
			share: 0.1,
			patch: 1,
			faults: [
				{
					renderers: ["OpenGL", "Cairo", "WebGL", "canvas"],
					what: "A miter beyond its limit becomes a bevel, and in AIR it is cut off at the limit"
				}
			]
		},
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "nested-layers",
			create: function() return new NestedLayers(),
			share: 0.05,
			patch: 1
		},
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "opaque-backgrounds",
			create: function() return new OpaqueBackgrounds(),
			share: 0.1,
			patch: 1
		},
		{
			name: "open-paths",
			create: function() return new OpenPaths(),
			share: 0.1,
			patch: 1,
			faults: [
				{
					renderers: ["OpenGL", "Cairo", "WebGL", "canvas"],
					what: "The side that closes a path has no line if another path or a rectangle follows in the same fill"
				}
			]
		},
		{
			// OpenFL doesn't smooth the edges of objects in space
			name: "perspective",
			create: function() return new Perspective(),
			share: 1,
			patch: 2,
			needsWindow: true
		},
		{
			name: "radial-gradients",
			create: function() return new RadialGradients(),
			share: 0.1,
			patch: 1,
			faults: [
				{
					renderers: ["OpenGL", "Cairo", "WebGL", "canvas"],
					what: "Gradients are half a pixel further to the left and up than AIR's, which shows in narrow rings"
				}
			]
		},
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "scale9-grids",
			create: function() return new Scale9Grids(),
			share: 0.05,
			patch: 1
		},
		{
			name: "scroll-rect-filters",
			create: function() return new ScrollRectFilters(),
			share: 0,
			patch: 0,
			faults: [
				{
					renderers: ["OpenGL", "WebGL"],
					what: "A filter gets all of an object, and not only what its scrollRect leaves"
				}
			]
		},
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "scroll-rects",
			create: function() return new ScrollRects(),
			share: 0.1,
			patch: 1
		},
		{
			name: "shadows",
			create: function() return new Shadows(),
			share: 0,
			patch: 0
		},
		{
			// As with skewed-objects
			name: "sized-objects",
			create: function() return new SizedObjects(),
			share: 0.5,
			patch: 3,
			faults: [
				{
					renderers: ["OpenGL", "Cairo", "WebGL", "canvas"],
					what: "The width or height of an object that is turned or skewed changes only one of its scales, and in AIR both"
				}
			]
		},
		{
			// A shape that is turned or skewed is drawn into a bitmap first, which makes its lines softer
			name: "skewed-objects",
			create: function() return new SkewedObjects(),
			share: 0.5,
			patch: 3
		},
		{
			// The smoothing of the letters
			name: "text",
			create: function() return new Text(),
			share: 1.5,
			patch: 1,
			faults: [
				{
					renderers: ["OpenGL", "Cairo", "WebGL", "canvas"],
					what: "Letters are drawn at whole pixels, up to one from their place, and lines of text too"
				}
			]
		},
		{
			// The smoothing of the letters
			name: "text-layouts",
			create: function() return new TextLayouts(),
			share: 1.5,
			patch: 2,
			faults: [
				{
					renderers: ["OpenGL", "Cairo", "WebGL", "canvas"],
					what: "A list has no bullets, a last line that doesn't fit is drawn in part, and autoSize leaves a field at another place"
				}
			]
		},
		{
			// The smoothing of the letters
			name: "text-transformed",
			create: function() return new TextTransformed(),
			share: 0.5,
			patch: 1,
			faults: [
				{
					renderers: ["OpenGL", "Cairo", "WebGL", "canvas"],
					what: "As with text"
				}
			]
		},
		{
			// Lines of one pixel are a little lighter or darker than AIR's
			name: "thin-lines",
			create: function() return new ThinLines(),
			share: 0.7,
			patch: 1
		},
		{
			name: "tile-color-transforms",
			create: function() return new TileColorTransforms(),
			share: 0.02,
			patch: 1,
			faults: [
				{
					renderers: ["OpenGL", "WebGL"],
					what: "The alpha of a tile's color transform is ignored"
				},
				{
					renderers: ["Cairo", "canvas"],
					what: "The color transforms of tiles are ignored"
				}
			]
		},
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "tiles",
			create: function() return new Tiles(),
			share: 0.02,
			patch: 1
		},
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "transparent-gradients",
			create: function() return new TransparentGradients(),
			share: 0.05,
			patch: 1
		},
		{
			// The edges of triangles aren't smoothed, and which pixel of a bitmap is the nearest
			name: "triangle-bitmaps",
			create: function() return new TriangleBitmaps(),
			share: 1.6,
			patch: 2,
			faults: [
				{
					renderers: ["Cairo"],
					what: "The bitmap is about one of its pixels too small in each triangle"
				}
			]
		},
		{
			// The edges of triangles aren't smoothed
			name: "triangle-perspective",
			create: function() return new TrianglePerspective(),
			share: 0.4,
			patch: 3,
			faults: [
				{
					renderers: ["Cairo", "canvas"],
					what: "Triangles are drawn without perspective"
				}
			]
		},
		{
			// Single pixels at edges, whose color is rounded in another way
			name: "triangles",
			create: function() return new Triangles(),
			share: 0.02,
			patch: 1
		},
		{
			name: "winding",
			create: function() return new Winding(),
			share: 0,
			patch: 0
		}
	];
}

typedef Scene =
{
	/**
		Also the name of its picture.
	**/
	var name:String;

	var create:Void->Sprite;
	var share:Float;
	var patch:Int;

	/**
		Whether it is right in a window only, which gives the stage a size.
	**/
	@:optional var needsWindow:Bool;

	/**
		What is wrong with it, until that is mended. The test fails when it is right again, so that this is taken away.
	**/
	@:optional var faults:Array<Fault>;
}

typedef Fault =
{
	/**
		"OpenGL", "Cairo", "WebGL" or "canvas".
	**/
	var renderers:Array<String>;

	var what:String;
}

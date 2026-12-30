package openfl.text._internal;

#if !flash
import haxe.io.Bytes;
import openfl.text.Font;
#if lime
import lime.system.System;
import lime.text.Font as LimeFont;
#end
#if (lime_cffi && !macro)
import lime._internal.backend.native.NativeCFFI;
import lime.text.harfbuzz.HBBlob;
import lime.text.harfbuzz.HBFTFont;
#end
#if lime_cairo
import lime.graphics.cairo.CairoFontFace;
import lime.graphics.cairo.CairoFTFontFace;
#end
#if (js && html5)
import js.Browser;
import js.html.CanvasElement;
import js.html.CanvasRenderingContext2D;
#end

/**
	A font as text is laid out with it: a `Font` or a font of the system, its
	metrics, and the widths of its glyphs in the units of its own design.

	There is one `TextFace` for each name and style, so its caches are shared
	by everything that uses the font.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(lime._internal.backend.native.NativeCFFI)
@:access(lime.text.Font)
@:access(openfl.text.Font)
@:access(openfl.text._internal.TextEngine)
@SuppressWarnings("checkstyle:FieldDocComment")
class TextFace
{
	// FreeType's load flags: outlines as designed, and outlines fitted to whole
	// pixels as Windows does it for text without smoothing. A TextField in Flash
	// spaces the fonts of the system by the widths of the second kind
	private static inline var LOAD_NO_HINTING:Int = 2;
	private static inline var LOAD_TARGET_MONO:Int = 2 << 16;

	private static var __embedded:Map<String, TextFace> = new Map();
	private static var __system:Map<String, TextFace> = new Map();
	private static var __fallbacks:Map<String, TextFace> = new Map();

	// All of these are in ems, so a size times one of them is in pixels. The ascent
	// and descent are the ones TextLine uses, which are not those of TextField

	public var ascent(default, null):Float;
	public var descent(default, null):Float;
	public var lineGap(default, null):Float;
	public var strikethroughOffset(default, null):Float;
	public var strikethroughThickness(default, null):Float;
	public var subscriptOffset(default, null):Float;
	public var subscriptScale(default, null):Float;
	public var superscriptOffset(default, null):Float;
	public var superscriptScale(default, null):Float;
	public var underlineOffset(default, null):Float;
	public var underlineThickness(default, null):Float;

	/** Whether the font came with the program, and not from the system. **/
	public var embedded(default, null):Bool;

	/** The font itself. `null` for a font of the system in a browser, which knows it by name. **/
	public var font(default, null):Font;

	/** How many of the units that glyph widths are counted in make an em. **/
	public var unitsPerEM(default, null):Int;

	#if lime_cairo
	/** The font as Cairo draws it, or `null` where there is none. **/
	public var cairoFace(get, never):CairoFontFace;

	private var __cairoFace:CairoFontFace;
	#end

	#if (js && html5)
	/** The style and family, as `CanvasRenderingContext2D.font` takes them around the size. **/
	public var cssFamily(default, null):String;

	public var cssStyle(default, null):String;

	private static var __context:CanvasRenderingContext2D;

	private var __textWidths:Map<String, Int> = new Map();
	#end

	private var __bold:Bool;
	private var __designAdvances:Map<Int, Int> = new Map();
	private var __spaceGlyph:Int = -1;

	// How wide the glyphs are in whole pixels, for the sizes that the font tells it for
	private var __deviceWidths:Map<Int, Bytes> = new Map();

	private var __fieldAscent:Float;
	private var __fieldDescent:Float;
	private var __fieldHeights:Map<Int, Array<Int>>;
	private var __hasCharacter:Map<Int, Bool> = new Map();
	private var __hintedAdvances:Map<Int, Map<Int, Int>> = new Map();
	private var __italic:Bool;
	private var __name:String;
	private var __averageWidth:Int = 0;
	private var __winAscent:Int = 0;
	private var __winDescent:Int = 0;
	#if (lime_cffi && !macro)
	private var __hbFont:HBFTFont;
	#end

	/**
		The font of this name and style.

		@param embedded Whether to look among the fonts of the program only.
		@return `null` where `embedded` is set and the program has no such font.
		A font that the system doesn't have is its serif font.
	**/
	public static function find(name:String, bold:Bool, italic:Bool, embedded:Bool):TextFace
	{
		if (name == null) name = "_serif";
		var key = (bold ? "b" : "-") + (italic ? "i" : "-") + name;

		var font = __findRegistered(name, bold, italic);
		if (font != null)
		{
			// a program can register another font of the same name later
			var face = __embedded.get(key);
			if (face == null || face.font != font)
			{
				face = new TextFace(font, name, bold, italic, true);
				__embedded.set(key, face);
			}
			return face;
		}
		if (embedded) return null;

		var face = __system.get(key);
		if (face == null)
		{
			#if (js && html5)
			face = new TextFace(null, name, bold, italic, false);
			#else
			font = __findSystem(name, bold, italic);
			if (font == null && name != "_serif") face = find("_serif", bold, italic, false);
			else
				face = new TextFace(font, name, bold, italic, false);
			#end
			__system.set(key, face);
		}
		return face;
	}

	private function new(font:Font, name:String, bold:Bool, italic:Bool, embedded:Bool)
	{
		this.font = font;
		this.embedded = embedded;
		__name = name;
		__bold = bold;
		__italic = italic;

		unitsPerEM = 2048;
		ascent = __fieldAscent = 0.891;
		descent = __fieldDescent = 0.216;
		lineGap = 0.15;
		underlineOffset = 0.106;
		underlineThickness = 0.073;
		strikethroughOffset = -0.259;
		strikethroughThickness = 0.05;
		subscriptOffset = 0.138;
		subscriptScale = 0.65;
		superscriptOffset = -0.477;
		superscriptScale = 0.65;

		#if lime
		if (font != null && font.unitsPerEM > 0)
		{
			unitsPerEM = font.unitsPerEM;
			ascent = __fieldAscent = font.ascender / unitsPerEM;
			descent = __fieldDescent = Math.abs(font.descender / unitsPerEM);
			__winAscent = font.ascender;
			__winDescent = Std.int(Math.abs(font.descender));

			if (font.underlineThickness > 0)
			{
				// FreeType gives the middle of the line, less half a unit if the thickness is odd, and the font its top
				underlineOffset = -(font.underlinePosition + (font.underlineThickness >> 1)) / unitsPerEM;
				underlineThickness = font.underlineThickness / unitsPerEM;
			}
		}
		#end

		#if (js && html5)
		__initializeCanvas();
		#elseif (lime_cffi && !macro)
		__readTables();
		#end
	}

	/**
		The face to use for a character that this one lacks. `null` where it has
		the character, or nothing better is known.
	**/
	public function getFallback(codePoint:Int):TextFace
	{
		if (hasCharacter(codePoint)) return null;
		// Flash draws no emoji from another font, but the box of this one
		if (codePoint >= 0x1F000 && codePoint < 0x20000) return null;

		// Fonts are made for scripts, which don't share blocks of 256
		var key = (__bold ? "b" : "-") + (__italic ? "i" : "-") + (codePoint >> 8);
		var face = __fallbacks.get(key);
		if (face != null && face.hasCharacter(codePoint)) return face;

		face = find("_serif", __bold, __italic, false);
		if (face.font == null || !face.hasCharacter(codePoint))
		{
			face = null;
			#if (lime_cffi && !macro)
			var font = __findSystemFallback(codePoint, __bold, __italic);
			if (font != null) face = new TextFace(font, font.fontName, __bold, __italic, false);
			#end
		}

		__fallbacks.set(key, face);
		return face;
	}

	/** Whether the font has a glyph for this character. A browser, which finds another font by itself, is not asked. **/
	public function hasCharacter(codePoint:Int):Bool
	{
		#if (lime_cffi && !macro)
		if (font == null || font.src == null) return true;
		var has = __hasCharacter.get(codePoint);
		if (has == null)
		{
			has = TextShaper.getGlyph(this, codePoint) != 0;
			__hasCharacter.set(codePoint, has);
		}
		return has;
		#else
		return true;
		#end
	}

	/** The ascent and descent, in whole pixels, of a line of a TextField with this font of the system. **/
	public function getFieldHeights(size:Int):Array<Int>
	{
		if (__fieldHeights != null)
		{
			var heights = __fieldHeights.get(size);
			if (heights != null) return heights;
		}
		if (__winAscent > 0)
		{
			return [Math.round(__winAscent * size / unitsPerEM), Math.round(__winDescent * size / unitsPerEM)];
		}
		return [Math.round(__fieldAscent * size), Math.round(__fieldDescent * size)];
	}

	/** How far apart the tab stops of a TextField are with this font of the system: four of its average letters. **/
	public function getFieldTab(size:Int):Int
	{
		return Math.round((__averageWidth > 0 ? __averageWidth / unitsPerEM : 0.44) * size) * 4;
	}

	/** The ascent, in ems, of a line of a TextField with this embedded font. **/
	public inline function getFieldAscent():Float
	{
		return __fieldAscent;
	}

	/** The descent, in ems, of a line of a TextField with this embedded font. **/
	public inline function getFieldDescent():Float
	{
		return __fieldDescent;
	}

	/**
		How many whole pixels wide TextLine in Flash makes a glyph of a font of the system: what the font says
		for this size, or else its design rounded.
	**/
	public function getWholeAdvance(glyph:Int, designAdvance:Int, size:Int):Int
	{
		var widths = __deviceWidths.get(size);
		if (widths != null && glyph >= 0 && glyph < widths.length) return widths.get(glyph);
		return Math.round(designAdvance * size / unitsPerEM);
	}

	private static function __findRegistered(name:String, bold:Bool, italic:Bool):Font
	{
		var plain = __getPlainName(name), style = name.substr(plain.length);
		if (style.indexOf(" Bold") > -1) bold = true;
		if (style.indexOf(" Italic") > -1) italic = true;
		var best:Font = null, bestScore = 0;

		for (font in Font.__registeredFonts)
		{
			if (font == null) continue;
			var fontName = font.fontName;
			var score = 0;
			// As for a TextField: "Test Bold" is the bold font of "Test", so that the style counts for more than how the
			// name is written, and where no font is both bold and italic the bold one is taken
			if (fontName == name) score = 4;
			else if (fontName != null && __getPlainName(fontName) == plain) score = 2;
			#if lime_cffi
			else if (font.__fontPath != null && (font.__fontPath == name || font.__fontPathWithoutDirectory == name)) score = 4;
			#end
			if (score == 0 || __isOfSystem(font)) continue;

			var fontBold = font.fontStyle == BOLD || font.fontStyle == BOLD_ITALIC || (fontName != null && fontName.indexOf(" Bold") > -1);
			var fontItalic = font.fontStyle == ITALIC || font.fontStyle == BOLD_ITALIC || (fontName != null && fontName.indexOf(" Italic") > -1);
			if (fontBold == bold) score += 5;
			if (fontItalic == italic) score += 4;

			if (score > bestScore #if (lime_cffi && !macro) && (font.src != null || font.__initialize()) #end)
			{
				best = font;
				bestScore = score;
			}
		}
		return best;
	}

	// Family names, without the style that follows them in the full name of a font
	private static function __getPlainName(name:String):String
	{
		for (style in [" Bold Italic", " Italic", " Bold", " Regular", " Normal"])
		{
			if (StringTools.endsWith(name, style)) return name.substr(0, name.length - style.length);
		}
		return name;
	}

	// TextEngine keeps the fonts of the system that it opened in the same list as those of the program
	private static function __isOfSystem(font:Font):Bool
	{
		#if (lime_cffi && !macro)
		#if mac
		// Lime names the folder for fonts that were added. Those that come with macOS are in another
		if (font.__fontPath != null && StringTools.startsWith(font.__fontPath, "/System/Library/Fonts/")) return true;
		#end
		var directory = System.fontsDirectory;
		return directory != null && directory != "" && font.__fontPath != null && StringTools.startsWith(font.__fontPath, directory);
		#else
		return false;
		#end
	}

	#if (lime_cffi && !macro)
	private static function __findSystem(name:String, bold:Bool, italic:Bool):Font
	{
		switch (name)
		{
			case "_sans", "_serif", "_typewriter":
				var font = TextEngine.getDefaultFont(name, bold, italic);
				if (font != null) return font;
				name = name == "_sans" ? "Arial" : name == "_serif" ? "Times New Roman" : "Courier New";
			default:
		}

		#if (lime >= "8.4.0")
		return __wrap(LimeFont.fromSystem(name, bold, italic));
		#elseif windows
		// Lime can't look for a font by its name yet. These come with every Windows
		var files = switch (name.toLowerCase())
		{
			case "arial", "helvetica": ["arial", "arialbd", "ariali", "arialbi"];
			case "times new roman", "times": ["times", "timesbd", "timesi", "timesbi"];
			case "courier new", "courier": ["cour", "courbd", "couri", "courbi"];
			case "verdana": ["verdana", "verdanab", "verdanai", "verdanaz"];
			case "georgia": ["georgia", "georgiab", "georgiai", "georgiaz"];
			case "tahoma": ["tahoma", "tahomabd", "tahoma", "tahomabd"];
			case "trebuchet ms": ["trebuc", "trebucbd", "trebucit", "trebucbi"];
			case "segoe ui": ["segoeui", "segoeuib", "segoeuii", "segoeuiz"];
			case "calibri": ["calibri", "calibrib", "calibrii", "calibriz"];
			case "consolas": ["consola", "consolab", "consolai", "consolaz"];
			case "impact": ["impact", "impact", "impact", "impact"];
			default: null;
		}
		return files == null ? null : __open(files[(bold ? 1 : 0) + (italic ? 2 : 0)] + ".ttf");
		#else
		return null;
		#end
	}

	private static function __findSystemFallback(codePoint:Int, bold:Bool, italic:Bool):Font
	{
		#if (lime >= "8.4.0")
		return __wrap(LimeFont.fromSystemFallback(TextUnicode.getString([codePoint], 0, 1), "_serif", bold, italic));
		#else
		// Every font has signs of its own in this range, so that another one has none for it
		if (codePoint >= 0xE000 && codePoint <= 0xF8FF) return null;
		var files = #if windows ["simsun.ttc", "msyh.ttc", "msgothic.ttc", "malgun.ttf", "segoeui.ttf", "seguisym.ttf"]; #elseif android ["NotoSansCJK-Regular.ttc", "DroidSansFallback.ttf", "NotoNaskhArabic-Regular.ttf", "NotoSansHebrew-Regular.ttf"]; #elseif (mac || ios || tvos) ["PingFang.ttc", "Arial Unicode.ttf"]; #else []; #end
		for (file in files)
		{
			var font = __open(file);
			if (font != null && new TextFace(font, file, bold, italic, false).hasCharacter(codePoint)) return font;
		}
		return null;
		#end
	}

	#if (lime >= "8.4.0")
	private static function __wrap(font:LimeFont):Font
	{
		if (font == null || font.src == null) return null;
		var result = new Font();
		result.__fromLimeFont(font);
		return result;
	}
	#else
	private static var __opened:Map<String, Font> = new Map();

	private static function __open(file:String):Font
	{
		if (!__opened.exists(file))
		{
			var path = System.fontsDirectory + "/" + file;
			__opened.set(file, #if sys sys.FileSystem.exists(path) ? Font.fromFile(path) : #end null);
		}
		return __opened.get(file);
	}
	#end

	/** The font ready to shape text at its design size, in 64ths of its units. **/
	private function __getDesignFont():HBFTFont
	{
		font.__setSize(unitsPerEM);
		if (__hbFont == null)
		{
			__hbFont = __createHBFont();
			__hbFont.loadFlags = LOAD_NO_HINTING;
		}
		return __hbFont;
	}

	/** The font ready to shape text at a size, with the widths Windows gives it there, in 64ths of a pixel. **/
	private function __getHintedFont(size:Int):HBFTFont
	{
		font.__setSize(size);
		var hbFont = __createHBFont();
		hbFont.loadFlags = LOAD_TARGET_MONO;
		return hbFont;
	}

	private function __createHBFont():HBFTFont
	{
		#if (lime >= "8.4.0")
		return new HBFTFont(font);
		#else
		// Before Lime 8.4 a font frees its face when it is collected, though HarfBuzz still has a
		// reference to it, and HarfBuzz crashed when it let go of that later. This one takes none:
		// it is only used by this class, which has the font
		return NativeCFFI.lime_hb_ft_font_create(font.src);
		#end
	}

	// Lime has the metrics in a font's hhea table. Flash takes them from OS/2, and the heights of fields from VDMX
	private function __readTables():Void
	{
		#if sys
		if (font == null) return;
		var read:Int->Int->Bytes = null, close:Void->Void = null, size = 0;
		try
		{
			var bytes:Bytes = null;
			if (font.__fontPath != null && sys.FileSystem.exists(font.__fontPath))
			{
				size = sys.FileSystem.stat(font.__fontPath).size;
				var input = sys.io.File.read(font.__fontPath, true);
				close = function() input.close();
				read = function(position, length)
				{
					input.seek(position, SeekBegin);
					return input.read(length);
				};
			}
			else
			{
				if (font.__fontID != null && openfl.utils.Assets.isLocal(font.__fontID)) bytes = openfl.utils.Assets.getBytes(font.__fontID);
				else
				{
					var resource = Reflect.field(Type.getClass(font), "resourceName");
					if (resource != null) bytes = haxe.Resource.getBytes(resource);
				}
				if (bytes != null)
				{
					size = bytes.length;
					read = function(position, length) return bytes.sub(position, length);
				}
				#if (lime >= "8.4.0")
				// A font that was made from bytes. Before Lime 8.4 the face of an HBFont was freed twice
				else if (font.src != null)
				{
					var blob:HBBlob = NativeCFFI.lime_hb_face_reference_blob(new HBFTFont(font).face);
					size = blob.length;
					read = function(position, length)
					{
						if (position < 0 || length < 0 || position > size - length) throw "The font ends before its table";
						var part = Bytes.alloc(length);
						return NativeCFFI.lime_bytes_from_data_pointer(blob.data + position, length, part);
					};
					// This also keeps it from being collected until then
					close = function() blob = null;
				}
				#end
			}
			if (read != null) __parseTables(read, size);
		}
		catch (e:Dynamic) {}
		if (close != null) close();
		#end
	}

	private function __parseTables(read:Int->Int->Bytes, size:Int):Void
	{
		inline function u16(bytes:Bytes, position:Int):Int
			return (bytes.get(position) << 8) | bytes.get(position + 1);
		inline function i16(bytes:Bytes, position:Int):Int
			return (u16(bytes, position) ^ 0x8000) - 0x8000;
		inline function u32(bytes:Bytes, position:Int):Int
			return (u16(bytes, position) << 16) | u16(bytes, position + 2);

		var offset = 0;
		if (read(0, 4).toString() == "ttcf")
		{
			var index = #if (lime >= "8.4.0") font.__fontFaceIndex #else 0 #end;
			offset = u32(read(12 + index * 4, 4), 0);
		}

		var count = u16(read(offset + 4, 2), 0);
		var directory = read(offset + 12, count * 16);
		for (i in 0...count)
		{
			var position = u32(directory, i * 16 + 8), length = u32(directory, i * 16 + 12);
			// FreeType leaves out a table that is not all in the file
			if (position < 0 || length < 0 || position > size - length) continue;
			switch (directory.sub(i * 16, 4).toString())
			{
				case "OS/2" if (length >= 78):
					var table = read(position, 78);
					ascent = i16(table, 68) / unitsPerEM;
					descent = -i16(table, 70) / unitsPerEM;
					lineGap = i16(table, 72) / unitsPerEM;
					subscriptScale = i16(table, 12) / unitsPerEM;
					subscriptOffset = i16(table, 16) / unitsPerEM;
					superscriptScale = i16(table, 20) / unitsPerEM;
					superscriptOffset = -i16(table, 24) / unitsPerEM;
					strikethroughThickness = i16(table, 26) / unitsPerEM;
					strikethroughOffset = -i16(table, 28) / unitsPerEM;
					__averageWidth = i16(table, 2);
					__winAscent = u16(table, 74);
					__winDescent = u16(table, 76);

				case "hdmx" if (length > 8 && !embedded):
					var table = read(position, length);
					var count = u16(table, 2), record = (table.get(4) << 24) | (table.get(5) << 16) | u16(table, 6);
					if (record <= 2) continue;
					for (i in 0...count)
					{
						var begin = 8 + i * record;
						if (begin + record <= length) __deviceWidths.set(table.get(begin), table.sub(begin + 2, record - 2));
					}
				case "VDMX" if (length > 6):
					var table = read(position, length);
					var ratios = u16(table, 4);
					for (r in 0...ratios)
					{
						// the first group for pixels as wide as they are high
						var x = table.get(6 + r * 4 + 1), start = table.get(6 + r * 4 + 2), end = table.get(6 + r * 4 + 3);
						// and for the character set of Windows: Windows leaves the others alone
						if (table.get(6 + r * 4) != 1) continue;
						if ((x == 0 && start == 0) || (x == 1 && start <= 1 && end >= 1))
						{
							__fieldHeights = new Map();
							var group = u16(table, 6 + ratios * 4 + r * 2);
							for (j in 0...u16(table, group))
							{
								var record = group + 4 + j * 6;
								__fieldHeights.set(u16(table, record), [i16(table, record + 2), -i16(table, record + 4)]);
							}
							break;
						}
					}

				default:
			}
		}
	}
	#else
	private static function __findSystem(name:String, bold:Bool, italic:Bool):Font
	{
		return null;
	}
	#end

	#if (js && html5)
	private function __initializeCanvas():Void
	{
		if (__context == null)
		{
			var canvas:CanvasElement = cast Browser.document.createElement("canvas");
			__context = canvas.getContext("2d");
		}

		var family = font != null ? font.fontName : __name;
		var bold = __bold, italic = __italic;
		if (font != null)
		{
			// a font that is bold itself is not made bolder
			if (family.indexOf(" Bold") > -1) bold = false;
			if (family.indexOf(" Italic") > -1) italic = false;
		}
		cssStyle = (italic ? "italic " : "normal ") + "normal " + (bold ? "bold " : "normal ");
		cssFamily = switch (family)
		{
			case "_sans": "Arial, Helvetica, sans-serif";
			case "_serif": "'Times New Roman', Times, serif";
			case "_typewriter": "'Courier New', Courier, monospace";
			default: "'" + StringTools.replace(StringTools.replace(family, "\\", ""), "'", "") + "'" + (embedded ? "" : ", 'Times New Roman', Times, serif");
		}

		__context.font = cssStyle + unitsPerEM + "px " + cssFamily;
		var metrics:Dynamic = __context.measureText("x");
		var known = embedded ? null : __getKnownMetrics(family);
		if (known != null)
		{
			ascent = known[0];
			descent = known[1];
		}
		else
		{
			// A canvas tells the metrics of a font's hhea table, and how those of its OS/2
			// table share an em. Fonts whose two tables differ have an em in the second
			var fontAscent:Null<Float> = metrics.fontBoundingBoxAscent, fontDescent:Null<Float> = metrics.fontBoundingBoxDescent;
			var emAscent:Null<Float> = metrics.emHeightAscent, emDescent:Null<Float> = metrics.emHeightDescent;
			if (fontAscent != null && fontDescent != null)
			{
				ascent = fontAscent / unitsPerEM;
				descent = fontDescent / unitsPerEM;
				if (font == null)
				{
					__fieldAscent = ascent;
					__fieldDescent = descent;
				}
				if (emAscent != null && emDescent != null && emAscent > 0)
				{
					var share = emAscent / (emAscent + emDescent);
					if (Math.abs(share - ascent / (ascent + descent)) > 0.002)
					{
						ascent = share;
						descent = 1 - share;
					}
				}
			}
		}
	}

	// What these fonts have in their OS/2 table
	private static function __getKnownMetrics(family:String):Array<Float>
	{
		return switch (family.toLowerCase())
		{
			case "_sans", "arial", "helvetica": [1491 / 2048, 431 / 2048];
			case "_serif", "times new roman", "times": [1420 / 2048, 442 / 2048];
			case "_typewriter", "courier new", "courier": [1255 / 2048, 386 / 2048];
			case "verdana": [1566 / 2048, 423 / 2048];
			case "georgia": [1549 / 2048, 444 / 2048];
			default: null;
		}
	}

	/** The width of some text in the units of the font's design, as the browser shapes it. **/
	private function __measure(text:String, kerning:Bool):Int
	{
		var key = (kerning ? "k" : "-") + text;
		var width = __textWidths.get(key);
		if (width == null)
		{
			__context.font = cssStyle + unitsPerEM + "px " + cssFamily;
			(cast __context : Dynamic).fontKerning = kerning ? "normal" : "none";
			width = Math.round(__context.measureText(text).width);
			__textWidths.set(key, width);
		}
		return width;
	}
	#end

	// Getters & Setters
	#if lime_cairo
	private function get_cairoFace():CairoFontFace
	{
		if (__cairoFace == null && font != null) __cairoFace = CairoFTFontFace.create(font, 0);
		return __cairoFace;
	}
	#end
}
#end
